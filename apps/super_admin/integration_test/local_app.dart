// The admin console on the local database, already signed in as an admin. Load the sample data first:
//   supabase/demo.sh
//   cd apps/super_admin && fvm flutter run -d chrome -t integration_test/local_app.dart

import 'package:flutter/material.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:super_admin/main.dart';

import 'support/fake_login.dart';
import 'support/local_phone.dart';

const _url = String.fromEnvironment(
  'SUPABASE_LOCAL',
  defaultValue: 'http://127.0.0.1:56321',
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;
  await HiveService().init();
  runApp(
    LocalPhone(
      url: _url,
      owner: FakeFirebaseUser(
        'demo-admin',
        email: 'admin@example.com',
        emailVerified: true,
      ),
      app: const AdminApp(),
      signedIn: true,
    ),
  );
}
