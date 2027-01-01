import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:super_admin/app/modules/couriers_screen.dart';
import 'package:super_admin/shared/admin_theme.dart';
import 'package:super_admin/shared/admin_widgets.dart';

final _now = DateTime(2026);

final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9'
  'awAAAABJRU5ErkJggg==',
);

class _Drivers extends Fake implements DriverRepo {
  final photosOf = {'kiki'};

  @override
  Future<Uint8List?> idPhoto(String id, IdPhoto photo) async =>
      photosOf.contains(id) ? _png : null;

  @override
  Future<void> deleteIdPhotos(String id) async => photosOf.remove(id);

  final saved = <Driver>[];
  final decided = <(String, DriverStatus)>[];

  static final _all = [
    for (final (id, name, status) in const [
      ('kiki', 'Kiki', DriverStatus.approved),
      ('rio', 'Rio', DriverStatus.suspended),
    ])
      Driver(id: id, name: name, status: status, createdAt: _now),
  ];

  @override
  Stream<List<Driver>> watchDecided({
    String search = '',
    bool latest = false,
    required int limit,
  }) => Stream.value([
    for (final d in _all)
      if (d.name.toLowerCase().contains(search)) d,
  ]);

  @override
  Stream<Driver?> watchDriver(String id) =>
      Stream.value(_all.firstWhere((d) => d.id == id));

  @override
  Future<Driver> updateDetails(Driver driver) async {
    saved.add(driver);
    return driver;
  }

  @override
  Future<Driver> setStatus(String id, DriverStatus status) async {
    decided.add((id, status));
    return Driver(id: id, name: id, status: status, createdAt: _now);
  }
}

class _Users extends Fake implements UserRepo {
  final changed = <(String, String)>[];
  Object? refuse;

  @override
  Future<void> changeLoginPhone(String userId, String phone) async {
    if (refuse case final error?) throw error;
    changed.add((userId, phone));
  }
}

class _Orders extends Fake implements OrderRepo {
  Object? refuse;
  GetOrdersRequest? asked;

  @override
  Future<List<OrderApp>> readOrders(GetOrdersRequest req) async {
    asked = req;
    if (refuse case final error?) throw error;
    return [_trip(111, OrderStatus.inTransit)];
  }
}

OrderApp _trip(int number, OrderStatus status) => OrderApp(
  id: '$number',
  number: number,
  products: const [],
  partnerId: 'a',
  status: status,
  driverId: 'kiki',
  lastUpdate: _now,
  createdAt: _now,
  orderBy: const UserApp(id: 'budi', name: 'Budi', phone: ''),
  payment: Payment(
    id: 'p',
    orderId: '$number',
    lastUpdate: _now,
    createdAt: _now,
    method: PaymentMethod.cash,
    amount: 25000,
    status: PaymentStatus.placed,
  ),
);

void main() {
  late _Orders orders;
  late _Users users;

  Future<_Drivers> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final drivers = _Drivers();
    orders = _Orders();
    users = _Users();
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          driverRepoProvider.overrideWithValue(drivers),
          orderRepoProvider.overrideWithValue(orders),
          userRepoProvider.overrideWithValue(users),
        ],
        child: MaterialApp(
          theme: adminDarkTheme,
          home: const Scaffold(body: CouriersScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return drivers;
  }

  testWidgets('details are checked and saved', (tester) async {
    final drivers = await open(tester);
    await tester.enterText(find.byType(TextField), 'rio');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(find.text('Kiki'), findsNothing);
    await tester.tap(find.text('Rio'));
    await tester.pumpAndSettle();

    Finder field(String label) => find.descendant(
      of: find.widgetWithText(AdminTextField, label),
      matching: find.byType(TextField),
    );
    await tester.enterText(field('Plat'), 'DB 1 AB');
    await tester.enterText(field('Nomor rekening'), '1234-5678 90');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Lengkapi bank'), findsOneWidget);
    expect(drivers.saved, isEmpty);
    await tester.enterText(field('Bank'), 'B' * 41);
    await tester.enterText(field('Nama pemilik rekening'), 'Rio Mandagi');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(find.textContaining('paling banyak 40'), findsOneWidget);
    expect(drivers.saved, isEmpty);
    await tester.enterText(field('Bank'), 'BRI');
    await tester.enterText(field('Nama pemilik rekening'), 'Rio Mandagi');
    await tester.ensureVisible(find.byType(Switch));
    await tester.tap(find.byType(Switch));
    await tester.ensureVisible(find.text('Simpan'));
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(drivers.saved.single.isBackup, isTrue);
    final saved = drivers.saved.single;
    expect((saved.id, saved.plate), ('rio', 'DB 1 AB'));
    expect(
      (saved.bank, saved.accountNumber, saved.accountOwner),
      ('BRI', '1234567890', 'Rio Mandagi'),
    );

    await tester.tap(find.text('Aktifkan'));
    await tester.pumpAndSettle();
    expect(drivers.decided, [('rio', DriverStatus.approved)]);
  });

  testWidgets('the login number is changed after a warning', (tester) async {
    await open(tester);
    await tester.tap(find.text('Kiki'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ganti nomor'));
    await tester.pumpAndSettle();
    expect(find.textContaining('foto KTP dan selfie, dan'), findsOneWidget);
    final phone = find.widgetWithText(AdminTextField, 'Nomor baru');
    final change = find.text('Ganti nomor login');

    await tester.enterText(phone, '123');
    await tester.tap(change);
    await tester.pumpAndSettle();
    expect(find.text('Nomor HP tidak valid'), findsOneWidget);

    await tester.enterText(phone, '0812 0000 0000');
    users.refuse = const AppException('phone_taken');
    await tester.tap(change);
    await tester.pumpAndSettle();
    expect(find.textContaining('sudah dipakai akun'), findsOneWidget);
    expect(users.changed, isEmpty);

    users.refuse = null;
    await tester.tap(change);
    await tester.pumpAndSettle();
    expect(users.changed, [('kiki', '+6281200000000')]);
    expect(change, findsNothing);
    expect(find.text('Nomor login diganti'), findsOneWidget);
  });

  testWidgets('the ID photos stay until the kurir asks to delete them', (
    tester,
  ) async {
    final drivers = await open(tester);
    final delete = find.text('Hapus foto KTP');
    await tester.tap(find.text('Rio')); // has none
    await tester.pumpAndSettle();
    expect(find.text('Tidak ada foto'), findsNWidgets(2));
    expect(delete, findsNothing);

    await tester.tap(find.text('Kiki'));
    await tester.pumpAndSettle();
    expect(find.text('Tidak ada foto'), findsNothing);
    for (final answer in ['Batal', 'Hapus foto']) {
      expect(drivers.photosOf, {'kiki'});
      await tester.ensureVisible(delete);
      await tester.tap(delete);
      await tester.pumpAndSettle();
      await tester.tap(find.text(answer));
      await tester.pumpAndSettle();
    }
    expect(drivers.photosOf, isEmpty);
    expect(find.text('Tidak ada foto'), findsNWidgets(2));
    expect(delete, findsNothing);
  });

  testWidgets('suspending warns about an order on the way', (tester) async {
    final drivers = await open(tester);
    await tester.tap(find.text('Kiki'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nonaktifkan'));
    await tester.pumpAndSettle();
    expect(find.textContaining('order #111 dan'), findsOneWidget);
    final asked = orders.asked!;
    expect((asked.driverId, asked.limit), ('kiki', 0));
    expect(asked.statuses, {OrderStatus.claimed, OrderStatus.inTransit});
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(drivers.decided, isEmpty);

    // Not knowing must not read as "no orders".
    orders.refuse = const AppException('network');
    await tester.tap(find.text('Nonaktifkan'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Cek dulu di halaman Order'), findsOneWidget);
    await tester.tap(find.text('Nonaktifkan').last);
    await tester.pumpAndSettle();
    expect(drivers.decided, [('kiki', DriverStatus.suspended)]);
  });
}
