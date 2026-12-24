// Smoke test: boots the real app against the hosted project, with nobody signed in.
//   melos run it:partner       # needs a device or emulator

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_flutter_commons/testing.dart';
import 'package:mapalus_partner/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('partner app boots to the sign-in screen', (tester) async {
    app.main();
    await pumpUntil(tester, find.byType(SignInScreen));
  });
}
