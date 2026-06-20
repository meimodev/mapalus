// Flutter Driver entrypoint for `flutter drive` (web/chromedriver). Required
// because super_admin is a web app and cannot use the on-device
// `flutter test integration_test` path the mobile apps use. See ADR-0011.
import 'package:integration_test/integration_test_driver.dart';

Future<void> main() => integrationDriver();
