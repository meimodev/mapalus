// Smoke test: boots the real mapalus_partner app against the Firebase emulator
// suite and exercises the shared seed helper. Proves the harness end-to-end.
// See ADR-0011.
//
// HOW TO RUN:
//   melos run emulators        # terminal 1 (from repo root)
//   melos run it:partner       # terminal 2 (needs a device/emulator)

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_flutter_commons/testing.dart';
import 'package:mapalus_partner/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('partner app boots against emulator + seed round-trips', (
    tester,
  ) async {
    // Boot the real app — bootstrap() connects Firestore/Auth/Storage to the
    // emulator because of --dart-define=useFirebaseEmulator=true.
    app.main();
    await pumpUntil(tester, find.byType(MaterialApp));

    // Now Firestore points at the emulator; reset and seed through the shared
    // helpers, then read back to prove the wiring.
    await clearEmulator();
    await seedPartner(id: 'smoke-partner', name: 'Toko Smoke');

    final doc = await FirebaseFirestore.instance
        .collection('partners')
        .doc('smoke-partner')
        .get();
    expect(doc.exists, isTrue);
    expect(doc.data()?['name'], 'Toko Smoke');
  });
}
