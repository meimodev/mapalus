import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart' show ThemeMode;
import 'package:flutter_test/flutter_test.dart';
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

  /// Like Android reading the SMS by itself, before the code screen shows.
  bool readsCodeItself = false;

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
    if (phoneNumber != phoneOwner?.phoneNumber) {
      verificationFailed(FirebaseAuthException(code: 'too-many-requests'));
    } else if (readsCodeItself) {
      verificationCompleted(
        PhoneAuthProvider.credential(verificationId: 'id', smsCode: '123456'),
      );
    } else {
      codeSent('id', 1);
    }
  }

  @override
  Future<UserCredential> signInWithCredential(AuthCredential credential) async {
    if ((credential as PhoneAuthCredential).smsCode != '123456') {
      throw FirebaseAuthException(code: 'invalid-verification-code');
    }
    signInAs(phoneOwner!);
    return FakeCredential();
  }

  /// Who the email belongs to. The right password is always `rahasia1`.
  FakeFirebaseUser? emailOwner;

  @override
  Future<UserCredential> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    if (email != emailOwner?.email || password != 'rahasia1') {
      throw FirebaseAuthException(code: 'invalid-credential');
    }
    signInAs(emailOwner!);
    return FakeCredential();
  }

  /// Who picks their account in the Google window. Null closes it.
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
  Future<UserCredential> createUserWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    signInAs(emailOwner!);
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
    this.opensEmailLink = false,
  });

  @override
  final String uid;
  @override
  final String? phoneNumber;
  @override
  final String? email;
  @override
  bool emailVerified;

  bool hasRole;
  bool opensEmailLink;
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
  Future<void> reload() async =>
      emailVerified = emailVerified || opensEmailLink;

  var verificationMails = 0;

  @override
  Future<void> sendEmailVerification([ActionCodeSettings? settings]) async =>
      verificationMails++;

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
  final calls = <String>[];

  @override
  Future<dynamic> rpc(
    String name, [
    DbRow params = const {},
    Map<String, Object> equals = const {},
  ]) async {
    calls.add(name);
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
  Future<void> invoke(String name) async {
    calls.add(name);
    onSetRole?.call();
  }

  @override
  Future<void> refreshLiveLogin() async => calls.add('refreshLiveLogin');
  @override
  Future<void> closeLiveStreams() async => calls.add('closeLiveStreams');
}
