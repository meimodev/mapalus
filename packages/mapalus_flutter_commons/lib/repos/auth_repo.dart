import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:mapalus_flutter_commons/services/services.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';

/// The Firebase login behind the current user. Their name and settings are in `UserApp`.
class AuthAccount {
  const AuthAccount({required this.uid, this.phone = '', this.email = ''});

  final String uid;

  /// Verified by SMS, `+62…`. Empty for a Google login.
  final String phone;

  /// Of the Google account they sign in with. Empty for a phone login.
  final String email;
}

/// Login by phone code or with Google (ADR-0012). The only file that may use `firebase_auth` and
/// `google_sign_in`. Failures are thrown as [AppException].
class AuthRepo {
  AuthRepo(
    this._auth,
    this._db,
    this._local, {
    required ScopedLogger logger,
    GoogleSignIn? google,
    this.now = DateTime.now,
  }) : _log = logger,
       _google = google;

  final FirebaseAuth _auth;

  /// Null on the web, where Firebase opens Google's window itself.
  final GoogleSignIn? _google;
  late final Future<void>? _googleReady = _google?.initialize();
  final SupabaseService _db;
  final LocalStorageService _local;
  final ScopedLogger _log;
  final DateTime Function() now;

  Timer? _renewal;
  String? _verificationId;
  int? _resendToken;
  ConfirmationResult? _webCode;

  /// The number that the code on its way adds to this account. Null when it signs in.
  String? _linking;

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
          email:
              user.providerData
                  .where((login) => login.providerId == 'google.com')
                  .firstOrNull
                  ?.email ??
              '',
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

  /// Limits per phone, whatever number is typed. An SMS costs money, and Firebase itself only limits
  /// each number (5 in 4 hours) and each IP address. This stops people, not someone who goes around the
  /// app: for that there is the SMS region policy in the Firebase console.
  static const _codePause = Duration(minutes: 1);
  static const _codeWindow = Duration(hours: 4);
  static const _codesPerWindow = 5;

  /// Oldest first. Times in the future, from a clock that was set back, do not count.
  List<DateTime> _recentCodes() {
    final time = now();
    return _local
        .readSentCodes()
        .where((at) => !at.isAfter(time) && time.difference(at) < _codeWindow)
        .toList();
  }

  /// How long until [sendCode] may send again.
  Duration get codeWait {
    final sent = _recentCodes();
    if (sent.isEmpty) return Duration.zero;
    final next = sent.length < _codesPerWindow
        ? sent.last.add(_codePause)
        : sent[sent.length - _codesPerWindow].add(_codeWindow);
    final wait = next.difference(now());
    return wait.isNegative ? Duration.zero : wait;
  }

  /// Counts the code before it is sent, so that two at once cannot both pass. One that failed to send
  /// does not count.
  Future<void> _countingCode(Future<void> Function() send) async {
    if (codeWait > Duration.zero) throw const AppException('code_wait');
    final at = now();
    await _local.saveSentCodes([..._recentCodes(), at]);
    try {
      await send();
    } catch (_) {
      await _local.saveSentCodes(_recentCodes()..remove(at));
      rethrow;
    }
  }

  /// Completes when the code is sent, or when Android read it by itself and is already signed in.
  /// With [link], it becomes the number of the current account instead, and [onReadLater] runs if
  /// Android does that by itself after the code was sent. Refused with `code_wait` during [codeWait].
  Future<void> sendCode(
    String phone, {
    bool link = false,
    void Function()? onReadLater,
  }) => _guard(
    'sendCode',
    () => _countingCode(() async {
      final number = phone.phoneCleanUseCountryCode;
      _linking = link ? number : null;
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
            sent.isCompleted ? onReadLater?.call() : sent.complete();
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
    }),
  );

  Future<void> confirmCode(String code) => _guard('confirmCode', () async {
    if (kIsWeb) {
      final sent = _webCode;
      if (sent == null) throw const AppException('session-expired');
      await sent.confirm(code);
      if (_linking != null) await _requireUser().getIdToken(true);
      return;
    }
    final id = _verificationId;
    if (id == null) throw const AppException('session-expired');
    await _usePhone(
      PhoneAuthProvider.credential(verificationId: id, smsCode: code),
    );
  });

  Future<void> _usePhone(PhoneAuthCredential credential) async {
    final number = _linking;
    if (number == null) {
      await _auth.signInWithCredential(credential);
      return;
    }
    final user = _requireUser();
    if ((user.phoneNumber ?? '').isEmpty) {
      await user.linkWithCredential(credential);
    } else if (user.phoneNumber != number) {
      // Otherwise Android read the code while it was typed.
      await user.updatePhoneNumber(credential);
    }
    await user.getIdToken(true); // now with the phone number in it
  }

  /// Reads the login again, as its phone number may have changed on another phone or in the other app.
  Future<void> refreshAccount() => _guard('refreshAccount', () async {
    await _requireUser().reload();
    await _requireUser().getIdToken(true);
  });

  // ── Google ─────────────────────────────────────────────────────────────────

  /// Always asks which account, or "Ganti akun" would come back with the same one.
  Future<void> signInWithGoogle() => _guard('signInWithGoogle', () async {
    final google = _google;
    if (google == null) {
      await _auth.signInWithPopup(
        GoogleAuthProvider()..setCustomParameters({'prompt': 'select_account'}),
      );
    } else {
      await _auth.signInWithCredential(await _pickAccount(google));
    }
  });

  /// Adds a Google login to the current (phone) account. For the phone apps only.
  Future<void> linkGoogle() => _guard('linkGoogle', () async {
    final user = _requireUser();
    await user.linkWithCredential(await _pickAccount(_google!));
    await user.getIdToken(true); // now with the email in it
  });

  Future<OAuthCredential> _pickAccount(GoogleSignIn google) async {
    await _googleReady;
    final account = await google.authenticate();
    final idToken = account.authentication.idToken;
    // Firebase keeps the login from here on, so Google's own session is not needed.
    await google.signOut();
    return GoogleAuthProvider.credential(idToken: idToken);
  }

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
      // Firebase has no name for this one: it does not send to this number, for some operators never.
      final code = (e.message ?? '').contains('Error code:39')
          ? 'sms_refused'
          : e.code;
      Error.throwWithStackTrace(AppException(code, detail: e.message), st);
    } on GoogleSignInException catch (e, st) {
      _log.error(operation, error: e, stackTrace: st);
      // Android also says canceled when the app's SHA-1 is missing in Firebase.
      final code = e.code == GoogleSignInExceptionCode.canceled
          ? 'popup-closed-by-user'
          : 'login_failed';
      Error.throwWithStackTrace(AppException(code, detail: e.description), st);
    }
  }
}
