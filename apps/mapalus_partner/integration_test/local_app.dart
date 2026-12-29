// The partner app on the local database, already signed in as one of the accounts of
// supabase/demo_partner.sql (load that first). Close and reopen the app to choose another account.
//   cd apps/mapalus_partner && fvm flutter run -t integration_test/local_app.dart
// On an Android device first: adb reverse tcp:56321 tcp:56321
//
// The order alarm with the app closed, as Firebase would deliver it (`adb shell am kill` closes it):
//   adb shell "run-as com.meimodev.revamp.mapalus_partner am broadcast --user 0 \
//     -n com.meimodev.revamp.mapalus_partner/io.flutter.plugins.firebase.messaging.FlutterFirebaseMessagingReceiver \
//     -a com.google.android.c2dm.intent.RECEIVE --es google.message_id 1 --es google.delivered_priority high \
//     --es google.original_priority high --es type order_alarm \
//     --es order_id de300014-0000-0000-0000-000000000000 --es title 'Pesanan antar sekarang' --es body 'Dapur Tante Mia'"
// For a shop: type shop_alarm, order_id de300001-0000-0000-0000-000000000000, account demo-toko.

import 'package:flutter/material.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_partner/app/modules/mode_gate/mode_gate_screen.dart';
import 'package:mapalus_partner/main.dart';

import '../../../packages/mapalus_flutter_commons/test/support/fake_login.dart';
import '../../../packages/mapalus_flutter_commons/test/support/local_phone.dart';

const _url = String.fromEnvironment(
  'SUPABASE_LOCAL',
  defaultValue: 'http://127.0.0.1:56321',
);

/// Skips the choice: --dart-define=ACCOUNT=demo-kurir-siap
const _account = String.fromEnvironment('ACCOUNT');

const _accounts = [
  ('demo-toko', '+628120000001', 'Toko ramai: semua status pesanan'),
  ('demo-toko-baru', '+628120000002', 'Toko baru: kosong dan tutup'),
  ('demo-laundry', '+628120000003', 'Laundry: pesanan per kilogram'),
  ('demo-kurir', '+628130000001', 'Kurir: trip aktif dan antrean'),
  ('demo-kurir-siap', '+628130000007', 'Kurir: siap, pesanan berdering'),
  ('demo-kurir-minus', '+628130000002', 'Kurir: saldo minus'),
  ('demo-kurir-menunggu', '+628130000003', 'Kurir: menunggu verifikasi'),
  ('demo-kurir-stop', '+628130000004', 'Kurir: ditangguhkan'),
  ('demo-kurir-belum', '+628130000005', 'Kurir: belum terdaftar'),
  ('demo-baru', '+628130000006', 'Akun baru: belum punya profil'),
];

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;
  await HiveService().init();
  await Hive.openBox<String>(partnerModeBox);
  await Jiffy.setLocale('id');
  runApp(const _ChooseAccount());
}

class _ChooseAccount extends StatefulWidget {
  const _ChooseAccount();

  @override
  State<_ChooseAccount> createState() => _ChooseAccountState();
}

class _ChooseAccountState extends State<_ChooseAccount> {
  FakeFirebaseUser? _owner = [
    for (final (uid, phone, _) in _accounts)
      if (uid == _account) FakeFirebaseUser(uid, phoneNumber: phone),
  ].firstOrNull;

  @override
  Widget build(BuildContext context) {
    if (_owner case final owner?) {
      return LocalPhone(
        url: _url,
        owner: owner,
        app: const MyApp(),
        signedIn: true,
        rings: true,
      );
    }
    return MaterialApp(
      home: Scaffold(
        appBar: AppBar(title: const Text('Pilih akun (database lokal)')),
        body: ListView(
          children: [
            for (final (uid, phone, label) in _accounts)
              ListTile(
                title: Text(label),
                subtitle: Text('$uid · $phone'),
                onTap: () => setState(
                  () => _owner = FakeFirebaseUser(uid, phoneNumber: phone),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
