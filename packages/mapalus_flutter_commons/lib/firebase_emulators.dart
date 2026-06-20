import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';

/// Compile-time switch that points the app at the local Firebase Emulator
/// Suite instead of production. Set by integration tests via
/// `--dart-define=useFirebaseEmulator=true`; absent (false) in every shipped
/// build, so the production path is unchanged. See ADR-0011.
const bool kUseFirebaseEmulator = bool.fromEnvironment('useFirebaseEmulator');

/// Default emulator ports — mirror the `emulators` block in each app's
/// `firebase.json`. Override only if you remap ports there too.
class FirebaseEmulatorPorts {
  const FirebaseEmulatorPorts._();
  static const int auth = 9099;
  static const int firestore = 8080;
  static const int storage = 9199;
}

/// Points Auth, Firestore and Storage at the local emulator suite. Call from
/// each app's `bootstrap()` *after* `Firebase.initializeApp()` and only when
/// [kUseFirebaseEmulator] is set.
///
/// This is production-safe code (Firebase SDKs only, no test packages) and is
/// exported from the main barrel. The Functions emulator is NOT wired here:
/// `cloud_functions` is not a dependency, and Firestore-triggered functions
/// (onCreate/onUpdate) fire server-side automatically once Firestore points at
/// the emulator. See ADR-0011.
Future<void> connectFirebaseEmulators({
  String? host,
  FirebaseEmulatorPorts ports = const FirebaseEmulatorPorts._(),
}) async {
  final resolvedHost = host ?? _defaultEmulatorHost;

  await FirebaseAuth.instance.useAuthEmulator(
    resolvedHost,
    FirebaseEmulatorPorts.auth,
  );
  FirebaseFirestore.instance.useFirestoreEmulator(
    resolvedHost,
    FirebaseEmulatorPorts.firestore,
  );
  await FirebaseStorage.instance.useStorageEmulator(
    resolvedHost,
    FirebaseEmulatorPorts.storage,
  );
}

/// Android emulators reach the host machine on `10.0.2.2`; everything else
/// (iOS simulator, desktop, web/chromedriver) on `localhost`. Shared by the
/// emulator connection and the test-side REST clear/seed helpers.
String get defaultFirebaseEmulatorHost {
  if (kIsWeb) return 'localhost';
  return defaultTargetPlatform == TargetPlatform.android
      ? '10.0.2.2'
      : 'localhost';
}

String get _defaultEmulatorHost => defaultFirebaseEmulatorHost;
