import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'package:mapalus_flutter_commons/firebase_emulators.dart';
import 'package:mapalus_flutter_commons/testing/clear_emulator.dart';

/// Programmatic, fully-automated login against the Auth emulator — the silent
/// "be logged in" precondition for tests that are NOT exercising the auth flow
/// itself (those use [humanGate] for real SMS instead). See ADR-0011.

/// Signs in via phone OTP using the emulator's fictional numbers. No real SMS:
/// the helper drives `verifyPhoneNumber`, reads the code the emulator "sent"
/// from its REST side-channel, and completes the credential. Mirrors the real
/// app's phone-auth path, so `currentUser.phoneNumber` is populated exactly as
/// in production.
Future<UserCredential> emulatorPhoneLogin(
  String phoneNumber, {
  String projectId = kEmulatorProjectId,
  String? host,
  Duration timeout = const Duration(seconds: 30),
}) async {
  final auth = FirebaseAuth.instance;
  await auth.setSettings(appVerificationDisabledForTesting: true);

  final completer = Completer<UserCredential>();

  await auth.verifyPhoneNumber(
    phoneNumber: phoneNumber,
    timeout: timeout,
    verificationCompleted: (credential) async {
      try {
        final cred = await auth.signInWithCredential(credential);
        if (!completer.isCompleted) completer.complete(cred);
      } catch (e, st) {
        if (!completer.isCompleted) completer.completeError(e, st);
      }
    },
    verificationFailed: (e) {
      if (!completer.isCompleted) completer.completeError(e);
    },
    codeSent: (verificationId, _) async {
      try {
        final code = await _readEmulatorSmsCode(
          phoneNumber: phoneNumber,
          projectId: projectId,
          host: host,
        );
        final credential = PhoneAuthProvider.credential(
          verificationId: verificationId,
          smsCode: code,
        );
        final cred = await auth.signInWithCredential(credential);
        if (!completer.isCompleted) completer.complete(cred);
      } catch (e, st) {
        if (!completer.isCompleted) completer.completeError(e, st);
      }
    },
    codeAutoRetrievalTimeout: (_) {},
  );

  return completer.future.timeout(timeout);
}

/// Signs in with email/password (super_admin path), creating the account in the
/// Auth emulator first if it does not exist.
Future<UserCredential> emulatorEmailLogin(String email, String password) async {
  final auth = FirebaseAuth.instance;
  try {
    return await auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
  } on FirebaseAuthException catch (e) {
    if (e.code == 'user-not-found' || e.code == 'invalid-credential') {
      return auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
    }
    rethrow;
  }
}

/// The Auth emulator exposes the codes it "sent" at
/// `/emulator/v1/projects/{id}/verificationCodes`. Polls briefly for the most
/// recent code addressed to [phoneNumber].
Future<String> _readEmulatorSmsCode({
  required String phoneNumber,
  required String projectId,
  String? host,
  int port = FirebaseEmulatorPorts.auth,
  Duration timeout = const Duration(seconds: 10),
}) async {
  final h = host ?? defaultFirebaseEmulatorHost;
  final uri = Uri.parse(
    'http://$h:$port/emulator/v1/projects/$projectId/verificationCodes',
  );

  final deadline = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(deadline)) {
    final res = await http.get(uri);
    if (res.statusCode < 300) {
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      final codes = (body['verificationCodes'] as List?) ?? const [];
      for (final entry in codes.reversed) {
        final map = entry as Map<String, dynamic>;
        if (map['phoneNumber'] == phoneNumber && map['code'] != null) {
          return map['code'] as String;
        }
      }
    }
    await Future.delayed(const Duration(milliseconds: 250));
  }
  throw StateError('No emulator SMS code found for $phoneNumber at $uri');
}
