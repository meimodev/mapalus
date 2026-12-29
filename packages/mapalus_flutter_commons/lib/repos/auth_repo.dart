import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:mapalus_flutter_commons/services/services.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';

/// The Firebase login behind the current user. Their name and settings are in `UserApp`.
class AuthAccount {
  const AuthAccount({
    required this.uid,
    this.phone = '',
    this.email = '',
    this.emailVerified = false,
  });

  final String uid;

  /// Verified by SMS, `+62…`. Empty for an email login.
  final String phone;
  final String email;
  final bool emailVerified;

  /// The database lets nobody register without one of these.
  bool get isVerified => phone.isNotEmpty || emailVerified;
}

/// Login by phone code, by email and password, or with Google (ADR-0012). The only file that may import
/// `firebase_auth`. Failures are thrown as [AppException].
class AuthRepo {
  AuthRepo(this._auth, this._db, {required ScopedLogger logger})
    : _log = logger;

  final FirebaseAuth _auth;
  final SupabaseService _db;
  final ScopedLogger _log;

  Timer? _renewal;
  String? _verificationId;
  int? _resendToken;
  ConfirmationResult? _webCode;
  bool _linking = false;

  /// Given to Supabase, which asks for it on every request. Null for a guest.
  static Future<String?> idToken() async =>
      FirebaseAuth.instance.currentUser?.getIdToken();

  AuthAccount? get account => _toAccount(_auth.currentUser);

  /// Emits on start, sign-in and sign-out.
  Stream<AuthAccount?> get accountChanges =>
      _auth.authStateChanges().map(_toAccount);

  AuthAccount? _toAccount(User? user) => user == null
      ? null
      : AuthAccount(
          uid: user.uid,
          phone: user.phoneNumber ?? '',
          email: user.email ?? '',
          emailVerified: user.emailVerified,
        );

  void dispose() => _renewal?.cancel();

  // ── Database access ────────────────────────────────────────────────────────

  /// Must finish before anything is read as this user: without the role in the token, Supabase
  /// quietly treats them as a guest. New accounts get the role once, from the `set-role` function.
  Future<void> openDatabaseAccess() => _guard('openDatabaseAccess', () async {
    final user = _requireUser();
    var token = await user.getIdTokenResult();
    if (token.claims?['role'] != 'authenticated') {
      await _db.invoke('set-role');
      token = await user.getIdTokenResult(true);
      if (token.claims?['role'] != 'authenticated') {
        throw const AppException('login_failed');
      }
    }
    await _db.refreshLiveLogin();
    _renewBefore(token.expirationTime);
  });

  /// Tokens last an hour, and live data stops when the one it holds expires.
  void _renewBefore(DateTime? expiry) {
    final left = (expiry ?? DateTime.now()).difference(DateTime.now());
    final wait = left - const Duration(minutes: 5);
    const soonest = Duration(seconds: 30);
    _renewal?.cancel();
    _renewal = Timer(wait < soonest ? soonest : wait, () async {
      try {
        final token = await _auth.currentUser?.getIdTokenResult(true);
        if (token == null) return;
        await _db.refreshLiveLogin();
        _renewBefore(token.expirationTime);
      } catch (e, st) {
        _log.error('renew login', error: e, stackTrace: st);
        _renewBefore(null);
      }
    });
  }

  // ── Phone ──────────────────────────────────────────────────────────────────

  /// Completes when the code is sent, or when Android read it by itself and is already signed in.
  /// With [link], the number is added to the current account instead.
  Future<void> sendCode(String phone, {bool link = false}) =>
      _guard('sendCode', () async {
        final number = phone.phoneCleanUseCountryCode;
        _linking = link;
        await _auth.setLanguageCode('id');
        if (kIsWeb) {
          _webCode = link
              ? await _requireUser().linkWithPhoneNumber(number)
              : await _auth.signInWithPhoneNumber(number);
          return;
        }
        final sent = Completer<void>();
        sent.future.ignore(); // it may fail before we get to await it below
        await _auth.verifyPhoneNumber(
          phoneNumber: number,
          forceResendingToken: _resendToken,
          verificationCompleted: (credential) async {
            try {
              await _usePhone(credential);
              if (!sent.isCompleted) sent.complete();
            } catch (e, st) {
              _log.error('automatic code', error: e, stackTrace: st);
              if (!sent.isCompleted) sent.completeError(e, st);
            }
          },
          verificationFailed: (e) {
            if (!sent.isCompleted) sent.completeError(e);
          },
          codeSent: (id, resendToken) {
            _verificationId = id;
            _resendToken = resendToken;
            if (!sent.isCompleted) sent.complete();
          },
          codeAutoRetrievalTimeout: (id) => _verificationId = id,
        );
        return sent.future;
      });

  Future<void> confirmCode(String code) => _guard('confirmCode', () async {
    if (kIsWeb) {
      final sent = _webCode;
      if (sent == null) throw const AppException('session-expired');
      await sent.confirm(code);
      if (_linking) await _requireUser().getIdToken(true);
      return;
    }
    final id = _verificationId;
    if (id == null) throw const AppException('session-expired');
    await _usePhone(
      PhoneAuthProvider.credential(verificationId: id, smsCode: code),
    );
  });

  Future<void> _usePhone(PhoneAuthCredential credential) async {
    if (!_linking) {
      await _auth.signInWithCredential(credential);
      return;
    }
    final user = _requireUser();
    await user.linkWithCredential(credential);
    await user.getIdToken(true); // now with the phone number in it
  }

  // ── Email ──────────────────────────────────────────────────────────────────

  Future<void> signInWithEmail(String email, String password) => _guard(
    'signInWithEmail',
    () => _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    ),
  );

  Future<void> signUpWithEmail(String email, String password) =>
      _guard('signUpWithEmail', () async {
        await _auth.createUserWithEmailAndPassword(
          email: email.trim(),
          password: password,
        );
        await sendEmailVerification();
      });

  /// Adds an email login to the current (phone) account. Call [sendEmailVerification] next; it is
  /// apart because the email stays linked when that mail cannot be sent.
  Future<void> linkEmail(String email, String password) => _guard(
    'linkEmail',
    () => _requireUser().linkWithCredential(
      EmailAuthProvider.credential(email: email.trim(), password: password),
    ),
  );

  Future<void> sendEmailVerification() =>
      _guard('sendEmailVerification', () async {
        await _auth.setLanguageCode('id');
        await _requireUser().sendEmailVerification();
      });

  /// Asks Firebase whether the link in the email was opened.
  Future<bool> checkEmailVerified() => _guard('checkEmailVerified', () async {
    await _requireUser().reload();
    final user = _requireUser();
    if (!user.emailVerified) return false;
    await user.getIdToken(true); // the database reads it from the token
    return true;
  });

  Future<void> sendPasswordReset(String email) =>
      _guard('sendPasswordReset', () async {
        await _auth.setLanguageCode('id');
        await _auth.sendPasswordResetEmail(email: email.trim());
      });

  // ── Google ─────────────────────────────────────────────────────────────────

  /// Web only, for the admin console. Always asks which account, or "Ganti akun" would come back
  /// with the same one.
  Future<void> signInWithGoogle() => _guard(
    'signInWithGoogle',
    () => _auth.signInWithPopup(
      GoogleAuthProvider()..setCustomParameters({'prompt': 'select_account'}),
    ),
  );

  // ───────────────────────────────────────────────────────────────────────────

  Future<void> signOut() => _guard('signOut', () async {
    _renewal?.cancel();
    await _auth.signOut();
    await _db.closeLiveStreams();
  });

  /// Firebase refuses to delete an account that signed in more than five minutes ago. Check first,
  /// so the profile is not already gone when it does. Both times come from Firebase's own clock.
  Future<void> requireRecentLogin() => _guard('requireRecentLogin', () async {
    final token = await _requireUser().getIdTokenResult(true);
    final signedIn = token.authTime;
    final now = token.issuedAtTime;
    if (signedIn == null ||
        now == null ||
        now.difference(signedIn) > const Duration(minutes: 4)) {
      throw const AppException('login_again');
    }
  });

  Future<void> deleteAccount() => _guard('deleteAccount', () async {
    _renewal?.cancel();
    await _requireUser().delete();
    await _db.closeLiveStreams();
  });

  User _requireUser() =>
      _auth.currentUser ?? (throw const AppException('not_signed_in'));

  Future<T> _guard<T>(String operation, Future<T> Function() body) async {
    try {
      return await body();
    } on FirebaseException catch (e, st) {
      _log.error(operation, error: e, stackTrace: st);
      Error.throwWithStackTrace(AppException(e.code, detail: e.message), st);
    }
  }
}
