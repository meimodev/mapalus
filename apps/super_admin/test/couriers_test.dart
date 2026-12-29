import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:super_admin/app/modules/couriers_screen.dart';
import 'package:super_admin/shared/admin_theme.dart';

final _now = DateTime(2026);

class _Drivers extends Fake implements DriverRepo {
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

  Future<_Drivers> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final drivers = _Drivers();
    orders = _Orders();
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          driverRepoProvider.overrideWithValue(drivers),
          orderRepoProvider.overrideWithValue(orders),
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

    final phone = find.byType(TextField).at(2); // after the search and the name
    await tester.enterText(phone, '123');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(drivers.saved, isEmpty);

    await tester.enterText(phone, '0812 0000 0000');
    await tester.enterText(find.byType(TextField).last, 'DB 1 AB');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    final saved = drivers.saved.single;
    expect(
      (saved.id, saved.phone, saved.plate),
      ('rio', '+6281200000000', 'DB 1 AB'),
    );

    await tester.tap(find.text('Aktifkan'));
    await tester.pumpAndSettle();
    expect(drivers.decided, [('rio', DriverStatus.approved)]);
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
