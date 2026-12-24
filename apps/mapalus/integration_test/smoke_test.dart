// Smoke test: boots the real mapalus consumer app on a device, as a guest.
// Run with `melos run it:consumer`. It only reads from the database.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mapalus/main.dart' as app;
import 'package:mapalus_flutter_commons/testing.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('consumer app boots', (tester) async {
    app.main();
    await pumpUntil(tester, find.byType(MaterialApp));

    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
