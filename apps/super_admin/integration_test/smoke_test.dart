// Smoke test: boots the real super_admin web console against the Firebase
// emulator suite, driven via `flutter drive` + chromedriver. See ADR-0011.
//
// HOW TO RUN:
//   melos run emulators                         # terminal 1
//   chromedriver --port=4444                     # terminal 2
//   melos run it:admin                           # terminal 3
//
// Admin auth is email/password — emulatorEmailLogin creates + signs in the test
// operator (no phone OTP here).

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mapalus_flutter_commons/testing.dart';
import 'package:super_admin/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('admin console boots against the emulator', (tester) async {
    // NOTE: do NOT call clearEmulator() here. On web the test runs inside Chrome,
    // so the emulator REST admin call is a cross-origin browser fetch the
    // emulator doesn't answer with CORS headers — it hangs. Reset web emulator
    // state out-of-band (restart the suite) instead. See ADR-0011 / clear_emulator.dart.
    app.main();
    await pumpUntil(tester, find.byType(MaterialApp));

    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
