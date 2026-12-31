// The main path through the real screens of both apps, on one device: a customer orders, the
// merchant accepts, a courier tops up, claims and delivers, the shop is credited, the customer rates.
// Balances are switched on in the local database while it runs, then put back.
//   supabase start               # then, for an Android device: adb reverse tcp:56321 tcp:56321
//   melos run it:order
// Only the Firebase login and push are replaced. Logins are signed with the local stack's public
// secret, so the hosted project refuses them. Skipped without SUPABASE_LOCAL.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mapalus/app/modules/order_detail/order_detail_screen.dart';
import 'package:mapalus/app/modules/order_detail/order_rating_screen.dart';
import 'package:mapalus/app/modules/ordering_flow/widgets/merchant_list_cards.dart';
import 'package:mapalus/app/modules/ordering_flow/widgets/step_order_summary.dart';
import 'package:mapalus/main.dart' as consumer;
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_flutter_commons/testing.dart';
import 'package:mapalus_partner/app/modules/kurir/kurir_onboarding_screen.dart';
import 'package:mapalus_partner/app/modules/kurir/tabs/queue_tab.dart';
import 'package:mapalus_partner/app/modules/mode_gate/mode_gate_screen.dart';
import 'package:mapalus_partner/app/widgets/photo_field.dart';
import 'package:mapalus_partner/main.dart' as partner;

import '../../../packages/mapalus_flutter_commons/test/support/fake_login.dart';
import '../../../packages/mapalus_flutter_commons/test/support/local_phone.dart';

const _url = String.fromEnvironment('SUPABASE_LOCAL');

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('order, accept, claim, deliver, rate', (tester) async {
    final run = DateTime.now().microsecondsSinceEpoch % 10000000;
    FakeFirebaseUser person(String name, String prefix) => FakeFirebaseUser(
      '$name-$run',
      phoneNumber: '+62$prefix${'$run'.padLeft(7, '0')}',
    );
    final customer = person('customer', '811');
    final merchant = person('merchant', '812');
    final courier = person('courier', '813');
    final shop = 'Warung $run';

    // What an admin does before anyone can order.
    final db = localDatabase(_url);
    addTearDown(db.dispose);
    final setting = await db
        .from('app_config')
        .select('value')
        .eq('key', 'balance')
        .single();
    Future<void> setBalance(Object? value) =>
        db.from('app_config').update({'value': value}).eq('key', 'balance');
    addTearDown(() => setBalance(setting['value']));
    await setBalance({
      'active': true,
      'service_fee': 3000,
      'commission_rate': 0.15,
    });
    final shopRow = await db
        .from('partners')
        .insert({
          'name': shop,
          'category': 'Makanan',
          'open_hour': '00:00',
          'close_hour': '23:59',
          'location': {'latitude': 1.31, 'longitude': 124.91, 'place': 'Uji'},
        })
        .select()
        .single();
    await db.from('products').insert({
      'partner_id': shopRow['id'],
      'name': 'Nasi $run',
      'category': 'Makanan',
      'type': 'FOOD',
      'unit': 'SERVE',
      'price': 15750,
      'weight': 350,
      'stock_count': 20,
    });
    await db.from('partner_invites').insert({
      'partner_id': shopRow['id'],
      'phone': merchant.phoneNumber,
    });

    await HiveService().init();
    await (await Hive.openBox<bool>('onboarding')).clear();
    await Hive.openBox<String>(partnerModeBox);
    await Jiffy.setLocale('id');

    Future<void> tap(Finder finder) async {
      await pumpUntil(tester, finder);
      await pumpFor(tester, const Duration(milliseconds: 600)); // animations
      await tester.ensureVisible(finder.first);
      await tester.pump();
      await tester.tap(finder.first);
      await tester.pump();
    }

    Future<void> tapText(String text) => tap(find.text(text));
    Future<void> tapButton(String label) =>
        tap(find.widgetWithText(MButton, label));
    // These pages build their buttons only once scrolled near.
    Future<void> scrollToButton(Type page, String label) async {
      final list = find.descendant(
        of: find.byType(page),
        matching: find.byType(Scrollable),
      );
      await pumpUntil(tester, list);
      await pumpFor(tester, const Duration(milliseconds: 600)); // animations
      await tester.scrollUntilVisible(
        find.widgetWithText(MButton, label),
        200,
        scrollable: list.first,
      );
      await tapButton(label);
    }

    Finder inCard(String text, Finder finder) =>
        find.descendant(of: find.widgetWithText(MCard, text), matching: finder);

    final star = find.byIcon(Icons.star_outline_rounded);

    Future<void> openApp(FakeFirebaseUser owner, Widget app) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(LocalPhone(url: _url, owner: owner, app: app));
    }

    // The page below keeps its own fields on screen while this one slides in.
    final signInField = find.descendant(
      of: find.byType(SignInScreen),
      matching: find.byType(EditableText),
    );
    Future<void> signIn(FakeFirebaseUser owner) async {
      await pumpUntil(tester, find.text('Kirim kode OTP'));
      await tester.enterText(signInField, owner.phoneNumber!.substring(3));
      await tapButton('Kirim kode OTP');
      await pumpUntil(tester, find.text('Masukkan kode OTP'));
      await tester.enterText(signInField, '123456');
    }

    Future<void> register(String name) async {
      await pumpUntil(tester, find.text('Hampir selesai'));
      await tester.enterText(signInField, name);
      await tapButton('Daftar & masuk');
    }

    Future<Map<String, dynamic>> order() =>
        db.from('orders').select().eq('partner_id', shopRow['id']).single();

    // ── The customer fills a basket as a guest, signs in at checkout and orders ──
    await openApp(customer, const consumer.MyApp());
    await tapButton('Mulai sekarang');
    await tapText('Makanan');
    await pumpUntil(tester, find.text('Cari makanan atau warung...'));
    await tester.enterText(find.byType(EditableText), shop);
    await tap(find.widgetWithText(FoundShop, shop));
    final addRice = find.descendant(
      of: find.widgetWithText(MenuRow, 'Nasi $run'),
      matching: find.byIcon(Icons.add_rounded),
    );
    await tap(addRice);
    await tap(addRice);
    await tap(find.byType(MFloatingCartBar));
    await tapButton('Lanjutkan');
    await tapButton('Masuk');
    await signIn(customer);
    await register('Budi');
    await tap(
      find.byType(DeliveryLocationRow),
    ); // may start at the phone's place
    await tapButton('Konfirmasi lokasi');
    await tapText('Antar nanti'); // "sekarang" is closed at night
    await tapText(DeliveryTimeName.morning.translate);
    await pumpUntil(tester, find.text('Biaya layanan'));
    await tapButton('Pesan sekarang');
    await pumpUntil(tester, find.text('Pesanan berhasil dibuat!'));
    final placed = await order();
    expect(placed['consumer_id'], customer.uid);
    expect(placed['payment']['method'], 'CASH'); // the only one, already chosen
    expect(placed['service_fee'], 3000);
    // Two plates of 15.750 and the service fee; the ongkir is the courier's.
    expect(placed['total_amount'] - placed['delivery_fee'], 34500);

    // ── The invited merchant accepts and asks for a courier ──
    await openApp(merchant, const partner.MyApp());
    await signIn(merchant);
    await tapText('Makanan & Minuman');
    await tapText('Pesanan');
    await tapButton('Terima');
    await tapButton('Terima & panggil kurir');
    await pumpUntilGone(tester, find.text('Terima & panggil kurir'));

    // ── A new courier signs up, is approved, claims and delivers ──
    await openApp(courier, const partner.MyApp());
    await signIn(courier);
    await register('Kiki');
    await tapText('Kurir Pengantaran');
    await tapButton('Daftar kurir');
    await pumpUntil(tester, find.byType(KurirOnboardingScreen));
    await pumpFor(tester, const Duration(milliseconds: 600)); // animations
    for (final (label, text) in [
      ('Bank', 'BRI'),
      ('Nomor rekening', '1234567890'),
      ('Nama pemilik rekening', 'Kiki'),
    ]) {
      final field = find.descendant(
        of: find.widgetWithText(MField, label),
        matching: find.byType(EditableText),
      );
      await tester.scrollUntilVisible(
        field,
        200,
        scrollable: find
            .descendant(
              of: find.byType(KurirOnboardingScreen),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.enterText(field, text);
      await tester.pump();
    }
    final id = File('${Directory.systemTemp.path}/ktp.jpg');
    final jpeg = await rootBundle.load('assets/images/category-buah.jpeg');
    await id.writeAsBytes(jpeg.buffer.asUint8List());
    for (final photo in IdPhoto.values) {
      final field = find.byWidgetPredicate(
        (w) => w is PhotoField && w.name == photo.label,
      );
      await tester.scrollUntilVisible(
        field,
        200,
        scrollable: find
            .descendant(
              of: find.byType(KurirOnboardingScreen),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      tester.widget<PhotoField>(field).onPicked(id);
      await tester.pump();
    }
    await scrollToButton(KurirOnboardingScreen, 'Daftar');
    await pumpUntil(tester, find.text('Menunggu verifikasi'));
    await db
        .from('drivers')
        .update({'status': 'APPROVED'})
        .eq('id', courier.uid);
    await tapText('Antrean');
    // Orders that earlier runs left behind come first.
    final queue = find.descendant(
      of: find.byType(QueueTab),
      matching: find.byType(Scrollable),
    );
    await pumpUntil(tester, queue);
    await tester.scrollUntilVisible(
      find.widgetWithText(MCard, shop),
      300,
      scrollable: queue,
    );
    await pumpUntil(tester, inCard(shop, find.text('Saldo kurang Rp. 34.500')));
    expect(inCard(shop, find.text('Ambil')), findsNothing);
    // An admin records it in the console.
    await db.from('balance_entries').insert({
      'driver_id': courier.uid,
      'kind': 'TOP_UP',
      'amount': 50000,
      'reference': 'UJI-$run',
      'recorded_by': 'uji',
    });
    await pumpUntil(tester, find.text('Saldo kamu Rp. 50.000'));
    await tap(inCard(shop, find.text('Ambil')));
    // Taking it opens the Dashboard; the queue behind it knows the new balance.
    await pumpUntil(
      tester,
      find.text('Saldo kamu Rp. 15.500', skipOffstage: false),
    );
    await tapButton('Sudah diambil');
    await tapButton('Tandai Diantar');
    await pumpUntilGone(tester, find.text('Tandai Diantar'));

    // ── The shop has its money: 31.500 less 15% ──
    await openApp(merchant, const partner.MyApp());
    await signIn(merchant);
    await pumpUntil(tester, find.text('Rp. 26.775'));
    await tapText('SALDO');
    await pumpUntil(tester, find.text('-Rp. 4.725'));
    expect(find.text('+Rp. 31.500'), findsOneWidget);

    // ── The customer sees it delivered and rates it, which finishes the order ──
    await openApp(customer, const consumer.MyApp());
    await tapText('Pesanan');
    await tapButton('Masuk');
    await signIn(customer);
    await tapText('Telah diantar');
    await scrollToButton(OrderDetailScreen, 'Beri rating pesanan');
    final riceStars = inCard('Rating untuk setiap item', star);
    final courierStars = inCard('Kiki', star);
    await pumpUntil(tester, courierStars);
    await tap(riceStars.at(3));
    await tap(courierStars.at(4));
    await scrollToButton(OrderRatingScreen, 'Kirim ulasan');
    await pumpUntil(tester, find.text('Terima kasih atas ulasanmu'));

    final done = await order();
    expect(done['status'], 'FINISHED');
    expect(done['driver_id'], courier.uid);
    expect(done['rating']['rate'], 4);
    expect(done['rating']['driver_rate'], 5);
    final rice = await db
        .from('products')
        .select('rating, partners(rating)')
        .eq('partner_id', shopRow['id'])
        .single();
    expect(rice['rating'], 4);
    expect(rice['partners']['rating'], 4);
  }, skip: _url.isEmpty);
}
