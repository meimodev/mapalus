// Smoke test: boots the real mapalus consumer app against the Firebase emulator
// suite. Proves the harness end-to-end. See ADR-0011.
//
// HOW TO RUN:
//   melos run emulators        # terminal 1 (from repo root)
//   melos run it:consumer      # terminal 2 (needs a device/emulator)

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mapalus/main.dart' as app;
import 'package:mapalus_flutter_commons/testing.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('consumer app boots against the emulator', (tester) async {
    await clearEmulator();

    app.main();
    await pumpUntil(tester, find.byType(MaterialApp));

    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
