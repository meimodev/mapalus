// Smoke test: boots the real console against the hosted project, with nobody signed in.
//   chromedriver --port=4444     # terminal 1
//   melos run it:admin           # terminal 2

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mapalus_flutter_commons/testing.dart';
import 'package:super_admin/app/auth/sign_in_screen.dart';
import 'package:super_admin/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('admin console boots to the sign-in screen', (tester) async {
    await app.main();
    await pumpUntil(tester, find.byType(AdminSignInScreen));
  });
}
