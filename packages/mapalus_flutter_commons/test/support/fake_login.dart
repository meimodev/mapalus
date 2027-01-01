import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart' show ThemeMode;
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:mapalus_flutter_commons/models/models.dart';
import 'package:mapalus_flutter_commons/services/services.dart';

/// Signs a token for the *local* Supabase stack, whose secret is the same public one on every machine.
String localToken(Map<String, Object?> claims) {
  String part(List<int> bytes) => base64Url.encode(bytes).replaceAll('=', '');
  final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
  final body = [
    part(utf8.encode(jsonEncode({'alg': 'HS256', 'typ': 'JWT'}))),
    part(utf8.encode(jsonEncode({'iat': now, 'exp': now + 3600, ...claims}))),
  ].join('.');
  const secret = 'super-secret-jwt-token-with-at-least-32-characters-long';
  final signature = Hmac(
    sha256,
    utf8.encode(secret),
  ).convert(ascii.encode(body));
  return '$body.${part(signature.bytes)}';
}

/// Stands in for Firebase: [signInAs] logs a person in, with tokens shaped like Firebase's.
class FakeFirebaseAuth extends Fake implements FirebaseAuth {
  final _changes = StreamController<User?>.broadcast();

  @override
  FakeFirebaseUser? currentUser;

  void signInAs(FakeFirebaseUser user) {
    currentUser = user;
    _changes.add(user);
  }

  @override
  Stream<User?> authStateChanges() async* {
    yield currentUser;
    yield* _changes.stream;
  }

  @override
  Future<void> setLanguageCode(String? languageCode) async {}

  /// Who the SMS code belongs to. The right code is always 123456.
  FakeFirebaseUser? phoneOwner;

  /// Why Firebase does not send the SMS.
  FirebaseAuthException? smsRefusal;

  /// Like Android reading the SMS by itself, before the code screen shows.
  bool readsCodeItself = false;

  /// Makes Android read the SMS that was already sent, while the code is being typed.
  void Function()? readCodeLater;

  @override
  Future<void> verifyPhoneNumber({
    String? phoneNumber,
    PhoneMultiFactorInfo? multiFactorInfo,
    required PhoneVerificationCompleted verificationCompleted,
    required PhoneVerificationFailed verificationFailed,
    required PhoneCodeSent codeSent,
    required PhoneCodeAutoRetrievalTimeout codeAutoRetrievalTimeout,
    String? autoRetrievedSmsCodeForTesting,
    Duration timeout = const Duration(seconds: 30),
    int? forceResendingToken,
    MultiFactorSession? multiFactorSession,
  }) async {
    void readCode() => verificationCompleted(
      PhoneAuthProvider.credential(verificationId: 'id', smsCode: '123456'),
    );
    if (smsRefusal case final refusal?) {
      verificationFailed(refusal);
    } else if (phoneNumber != phoneOwner?.phoneNumber) {
      verificationFailed(FirebaseAuthException(code: 'too-many-requests'));
    } else if (readsCodeItself) {
      readCode();
    } else {
      readCodeLater = readCode;
      codeSent('id', 1);
    }
  }

  @override
  Future<UserCredential> signInWithCredential(AuthCredential credential) async {
    if (credential is PhoneAuthCredential) {
      if (credential.smsCode != '123456') {
        throw FirebaseAuthException(code: 'invalid-verification-code');
      }
      signInAs(phoneOwner!);
    } else {
      signInAs(googleOwners[(credential as OAuthCredential).idToken]!);
    }
    return FakeCredential();
  }

  /// Who each Google token belongs to, see [FakeGoogle].
  final googleOwners = <String, FakeFirebaseUser>{};

  /// Who picks their account in the console's Google window. Null closes it.
  FakeFirebaseUser? googleOwner;
  AuthProvider? popup;

  @override
  Future<UserCredential> signInWithPopup(AuthProvider provider) async {
    popup = provider;
    if (googleOwner == null) {
      throw FirebaseAuthException(code: 'popup-closed-by-user');
    }
    signInAs(googleOwner!);
    return FakeCredential();
  }

  @override
  Future<void> signOut() async {
    currentUser = null;
    _changes.add(null);
  }
}

class FakeFirebaseUser extends Fake implements User {
  FakeFirebaseUser(
    this.uid, {
    this.phoneNumber,
    this.email,
    this.emailVerified = false,
    this.hasRole = true,
  });

  @override
  final String uid;
  @override
  String? phoneNumber;
  @override
  String? email;
  @override
  final bool emailVerified;

  bool hasRole;
  DateTime signedInAt = DateTime.now();
  var refreshes = 0;
  var deleted = false;

  @override
  Future<String> getIdToken([bool forceRefresh = false]) async {
    if (forceRefresh) refreshes++;
    return localToken({
      'iss': 'https://securetoken.google.com/mapalus-a26af',
      'aud': 'mapalus-a26af',
      'sub': uid,
      if (hasRole) 'role': 'authenticated',
      'phone_number': ?phoneNumber,
      'email': ?email,
      'email_verified': emailVerified,
    });
  }

  @override
  Future<IdTokenResult> getIdTokenResult([bool forceRefresh = false]) async {
    await getIdToken(forceRefresh);
    return FakeToken(
      claims: {if (hasRole) 'role': 'authenticated'},
      authTime: signedInAt,
    );
  }

  @override
  List<UserInfo> get providerData => [
    if (email != null) FakeGoogleLogin(email),
  ];

  /// The email behind the Google token that [linkWithCredential] gets.
  String? googleEmail;

  /// The number behind the SMS code that [linkWithCredential] gets. The right code is 123456.
  String? smsPhone;

  /// A number added or changed on another phone, seen after [reload].
  String? phoneElsewhere;

  @override
  Future<void> reload() async => phoneNumber = phoneElsewhere ?? phoneNumber;

  @override
  Future<UserCredential> linkWithCredential(AuthCredential credential) async {
    if (credential is PhoneAuthCredential) {
      if (credential.smsCode != '123456') {
        throw FirebaseAuthException(code: 'invalid-verification-code');
      }
      if (phoneNumber != null) {
        throw FirebaseAuthException(code: 'provider-already-linked');
      }
      phoneNumber = smsPhone;
      return FakeCredential();
    }
    if (googleEmail == null) {
      throw FirebaseAuthException(code: 'credential-already-in-use');
    }
    email = googleEmail;
    return FakeCredential();
  }

  /// Another account has the number behind the SMS code.
  var smsPhoneTaken = false;

  @override
  Future<void> updatePhoneNumber(PhoneAuthCredential credential) async {
    if (credential.smsCode != '123456') {
      throw FirebaseAuthException(code: 'invalid-verification-code');
    }
    if (smsPhoneTaken) {
      throw FirebaseAuthException(code: 'credential-already-in-use');
    }
    phoneNumber = smsPhone;
  }

  /// Makes [delete] fail, like a connection that drops.
  var refusesDelete = false;

  @override
  Future<void> delete() async {
    if (refusesDelete) {
      throw FirebaseAuthException(code: 'network-request-failed');
    }
    deleted = true;
  }
}

class FakeCredential extends Fake implements UserCredential {}

class FakeGoogleLogin extends Fake implements UserInfo {
  FakeGoogleLogin(this.email);

  @override
  final String providerId = 'google.com';
  @override
  final String? email;
}

/// Google's own window. [picks] is the token of the chosen account; null closes the window.
class FakeGoogle extends Fake implements GoogleSignIn {
  String? picks;
  final calls = <String>[];

  @override
  Future<void> initialize({
    String? clientId,
    String? serverClientId,
    String? nonce,
    String? hostedDomain,
  }) async => calls.add('initialize');

  @override
  Future<GoogleSignInAccount> authenticate({
    List<String> scopeHint = const [],
  }) async {
    calls.add('authenticate');
    if (picks == null) {
      throw const GoogleSignInException(
        code: GoogleSignInExceptionCode.canceled,
      );
    }
    return FakeGoogleAccount(picks!);
  }

  @override
  Future<void> signOut() async => calls.add('signOut');
}

class FakeGoogleAccount extends Fake implements GoogleSignInAccount {
  FakeGoogleAccount(this._token);

  final String _token;

  @override
  GoogleSignInAuthentication get authentication =>
      GoogleSignInAuthentication(idToken: _token);
}

class FakeToken extends Fake implements IdTokenResult {
  FakeToken({required this.claims, required this.authTime});

  @override
  final Map<String, dynamic> claims;
  @override
  final DateTime authTime;
  @override
  final DateTime issuedAtTime = DateTime.now();
  @override
  DateTime get expirationTime => issuedAtTime.add(const Duration(hours: 1));
}

/// The saved user and theme, without Hive.
class FakeLocalStorage extends Fake implements LocalStorageService {
  UserApp? user;

  @override
  UserApp? readUser() => user;
  @override
  void saveUser(UserApp user) => this.user = user;
  @override
  Future<void> deleteUser() async => user = null;

  List<DateTime> sentCodes = [];

  @override
  List<DateTime> readSentCodes() => sentCodes;
  @override
  Future<void> saveSentCodes(List<DateTime> times) async => sentCodes = times;

  ThemeMode themeMode = ThemeMode.system;

  @override
  ThemeMode readThemeMode() => themeMode;
  @override
  Future<void> saveThemeMode(ThemeMode mode) async => themeMode = mode;
}

/// A profile as the database returns it.
const budiRow = {'id': 'budi', 'name': 'Budi', 'phone': '+62812'};

/// The database, as far as signing in needs it.
class FakeOnlineStorage extends Fake implements OnlineStorageService {
  FakeOnlineStorage([this.calls]);

  /// Where to note what is removed, such as between the calls of [FakeDb].
  final List<String>? calls;

  @override
  Future<void> remove(String bucket, List<String> paths) async =>
      calls?.addAll(paths);
}

class FakeDb extends Fake implements SupabaseService {
  /// Answer to `claim_profile`; replace it to delay or fail.
  Future<Object?> Function() profile = () async => [budiRow];
  void Function()? onSetRole;

  /// What the registration sent.
  DbRow? registered;
  final calls = <String>[];

  @override
  Future<dynamic> rpc(
    String name, [
    DbRow params = const {},
    Map<String, Object> equals = const {},
  ]) async {
    calls.add(name);
    if (name == 'register_profile') registered = params;
    return switch (name) {
      'claim_profile' => await profile(),
      'register_profile' => {...budiRow, 'name': params['p_name']},
      _ => null,
    };
  }

  /// The saved profile, and what each edit sent.
  final row = <String, dynamic>{...budiRow};
  final edits = <DbRow>[];

  @override
  Future<DbRow> update(
    String table,
    String id,
    DbRow values, {
    Map<String, Object> when = const {},
  }) async {
    edits.add(values);
    await Future<void>.delayed(Duration.zero);
    return {...row..addAll(values)};
  }

  @override
  Future<void> invoke(String name, [DbRow? body]) async {
    calls.add(name);
    onSetRole?.call();
  }

  @override
  Future<void> refreshLiveLogin() async => calls.add('refreshLiveLogin');
  @override
  Future<void> closeLiveStreams() async => calls.add('closeLiveStreams');
}
