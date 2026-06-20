import 'package:http/http.dart' as http;
import 'package:mapalus_flutter_commons/firebase_emulators.dart';

/// The Firebase project the emulator suite runs under — matches every app's
/// `firebase_options.dart` / `firebase.json`.
const String kEmulatorProjectId = 'mapalus-a26af';

/// Wipes all Firestore documents and Auth accounts from the running emulator,
/// for test isolation. Call from `setUp`/`tearDown`. Hits the emulator REST
/// admin endpoints directly (no Firebase init required). See ADR-0011.
///
/// VM/mobile only. On web the test runs inside Chrome, so these become
/// cross-origin browser fetches the emulator does not answer with CORS headers —
/// the call hangs. For web (`flutter drive`) tests, reset emulator state
/// out-of-band (restart the suite) instead of calling this.
Future<void> clearEmulator({
  String projectId = kEmulatorProjectId,
  String? host,
}) async {
  await Future.wait([
    clearFirestoreEmulator(projectId: projectId, host: host),
    clearAuthEmulator(projectId: projectId, host: host),
  ]);
}

Future<void> clearFirestoreEmulator({
  String projectId = kEmulatorProjectId,
  String? host,
  int port = FirebaseEmulatorPorts.firestore,
}) async {
  final h = host ?? defaultFirebaseEmulatorHost;
  final uri = Uri.parse(
    'http://$h:$port/emulator/v1/projects/$projectId/databases/(default)/documents',
  );
  final res = await http.delete(uri);
  if (res.statusCode >= 300) {
    throw StateError(
      'clearFirestoreEmulator failed: ${res.statusCode} ${res.body}',
    );
  }
}

Future<void> clearAuthEmulator({
  String projectId = kEmulatorProjectId,
  String? host,
  int port = FirebaseEmulatorPorts.auth,
}) async {
  final h = host ?? defaultFirebaseEmulatorHost;
  final uri = Uri.parse(
    'http://$h:$port/emulator/v1/projects/$projectId/accounts',
  );
  final res = await http.delete(uri);
  if (res.statusCode >= 300) {
    throw StateError('clearAuthEmulator failed: ${res.statusCode} ${res.body}');
  }
}
