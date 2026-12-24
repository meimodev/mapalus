import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_partner/app/modules/home/orders/orders_controller.dart';
import 'package:mapalus_partner/app/modules/mode_gate/mode_gate_screen.dart';
import 'package:mapalus_partner/shared/app_router.dart';

import 'golden/golden_harness.dart';

const _courier = UserApp(id: 'kiki', name: 'Kiki', phone: '+6281234567890');
const _merchant = UserApp(
  id: 'mia',
  name: 'Mia',
  phone: '+6281200000000',
  partnerId: 'warung',
);

OrderApp _order(
  String id,
  OrderStatus status, {
  FulfillmentType fulfillment = FulfillmentType.needsDriver,
  String partnerId = 'warung',
  DateTime? createdAt,
}) => OrderApp(
  id: id,
  products: const [],
  partnerId: partnerId,
  partnerName: 'Toko Warung',
  status: status,
  fulfillment: fulfillment,
  deliveryFee: 5000,
  lastUpdate: DateTime.now(),
  createdAt: createdAt ?? DateTime.now(),
  orderBy: const UserApp(id: 'budi', name: 'Budi', phone: '+62812'),
  payment: Payment(
    id: 'p',
    orderId: id,
    lastUpdate: DateTime.now(),
    createdAt: DateTime.now(),
    method: PaymentMethod.cash,
    amount: 25000,
    status: PaymentStatus.placed,
  ),
);

class _Drivers extends Fake implements DriverRepo {
  final live = StreamController<Driver?>();
  final registered = <Driver>[];
  Object? refuse;

  @override
  Stream<Driver?> watchDriver(String id) async* {
    yield null;
    yield* live.stream;
  }

  @override
  Future<Driver> register(Driver driver) async {
    if (refuse case final error?) throw error;
    registered.add(driver);
    live.add(driver);
    return driver;
  }
}

class _Orders extends Fake implements OrderRepo {
  final pool = StreamController<List<PoolOrder>>();
  final mine = StreamController<List<OrderApp>>();
  final queue = StreamController<List<OrderApp>>.broadcast();
  OrderApp? detail;
  final calls = <String>[];
  Object? refuse;

  Future<OrderApp> _call(String call) async {
    calls.add(call);
    if (refuse case final error?) throw error;
    return _order('x', OrderStatus.accepted);
  }

  @override
  Stream<List<PoolOrder>> readDriverPoolStream() => pool.stream;
  @override
  Stream<List<OrderApp>> readDriverOrdersStream(String id) => mine.stream;
  @override
  Stream<List<OrderApp>> readOrdersStream(GetOrdersRequest req) => queue.stream;
  @override
  Stream<OrderApp> readOrderDetailStream(String id) => Stream.value(detail!);
  @override
  Future<bool> claimOrder(String id) async {
    await _call('claim $id');
    return id != 'taken';
  }

  @override
  Future<OrderApp> acceptOrder(String id, FulfillmentType by) =>
      _call('accept $id ${by.name}');
  @override
  Future<OrderApp> cancelOrder(String id, [String reason = '']) =>
      _call('cancel $id $reason');
}

class _Session extends CurrentSession {
  _Session(this.start);
  final UserApp start;
  @override
  Session build() => Session(SessionStatus.signedIn, user: start);
  void set(UserApp? user) => state = Session(
    user == null ? SessionStatus.guest : SessionStatus.signedIn,
    user: user,
  );
}

void main() {
  useOfflineHttp();
  late _Drivers drivers;
  late _Orders orders;
  late _Session session;
  late ProviderContainer container;

  Future<void> start(
    WidgetTester tester,
    UserApp who, [
    PartnerMode? mode,
  ]) async {
    await setGoldenSurface(tester);
    final box = await Hive.openBox<String>(
      partnerModeBox,
      bytes: Uint8List(0), // in memory
    );
    addTearDown(box.close);
    if (mode != null) await box.put(who.id, mode.name);
    drivers = _Drivers();
    orders = _Orders();
    session = _Session(who);
    await tester.pumpWidget(
      ProviderScope(
        retry: retryNetwork,
        overrides: [
          currentSessionProvider.overrideWith(() => session),
          driverRepoProvider.overrideWithValue(drivers),
          orderRepoProvider.overrideWithValue(orders),
        ],
        child: ScreenUtilInit(
          designSize: kGoldenSurface,
          builder: (_, _) => Consumer(
            builder: (_, ref, _) => MaterialApp.router(
              theme: appThemeData,
              routerConfig: ref.watch(appRouterProvider),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    container = ProviderScope.containerOf(
      tester.element(find.byType(Scaffold).first),
    );
  }

  testWidgets('without a shop: sign up as courier, then take an order', (
    tester,
  ) async {
    await start(tester, _courier);
    expect(find.text('Makanan & Minuman'), findsNothing);
    expect(find.text('Laundry'), findsNothing);

    await tester.tap(find.text('Kurir Pengantaran'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Daftar kurir'));
    await tester.pumpAndSettle();

    // Name and phone come from the profile. A refusal must not look like success.
    drivers.refuse = const AppException('network');
    await tester.tap(find.widgetWithText(MButton, 'Daftar'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Koneksi internet'), findsOneWidget);
    drivers.refuse = null;
    await tester.tap(find.widgetWithText(MButton, 'Daftar'));
    await tester.pumpAndSettle();
    expect(drivers.registered.single.id, 'kiki');
    expect(drivers.registered.single.phone, '+6281234567890');
    expect(find.text('Menunggu verifikasi'), findsOneWidget);

    drivers.live.add(
      drivers.registered.single.copyWith(status: DriverStatus.approved),
    );
    orders.pool.addError(const AppException('network'));
    await tester.pumpAndSettle();
    expect(find.text('Belum ada pesanan di antrean.'), findsNothing);
    orders.mine.add([]);
    orders.pool.add([
      const PoolOrder(
        id: 'taken',
        partnerName: 'Toko Warung',
        deliveryFee: 5000,
      ),
    ]);
    await tester.pumpAndSettle(const Duration(seconds: 5));

    await tester.tap(find.text('Ambil'));
    await tester.pumpAndSettle();
    expect(orders.calls, ['claim taken']);
    expect(find.text('Pesanan sudah diambil kurir lain.'), findsOneWidget);
  });

  testWidgets('the mode belongs to the account, not the phone', (tester) async {
    await start(tester, _courier, PartnerMode.kurir);
    expect(find.text('Daftar kurir'), findsOneWidget);
    session.set(_merchant);
    await tester.pumpAndSettle();
    expect(find.text('Makanan & Minuman'), findsOneWidget);
    session.set(null);
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    expect(find.byType(SignInScreen), findsOneWidget);
  });

  Future<void> openOrder(WidgetTester tester, OrderApp order) async {
    orders.detail = order;
    unawaited(
      container.read(appRouterProvider).push('/order-detail', extra: order.id),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('merchant accepts, and cancels what no courier has taken', (
    tester,
  ) async {
    await Jiffy.setLocale('id');
    await start(
      tester,
      _merchant,
      PartnerMode.kurir,
    ); // both roles in one account
    await openOrder(tester, _order('a', OrderStatus.placed));
    await tester.tap(find.text('Terima Pesanan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pakai kurir'));
    await tester.pumpAndSettle();
    expect(orders.calls, ['accept a needsDriver']);
    expect(find.text('Pakai kurir'), findsNothing);

    await openOrder(tester, _order('b', OrderStatus.accepted));
    await tester.tap(find.text('Batalkan').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Tidak ada kurir');
    await tester.pump();
    orders.refuse = const AppException('order_not_available');
    await tester.tap(find.widgetWithText(MButton, 'Batalkan pesanan'));
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    expect(orders.calls.last, 'cancel b Tidak ada kurir');
    expect(find.text('Status pesanan ini sudah berubah'), findsOneWidget);
  });

  testWidgets('no merchant actions on somebody else\'s order', (tester) async {
    await Jiffy.setLocale('id');
    await start(tester, _courier, PartnerMode.kurir);
    await openOrder(tester, _order('c', OrderStatus.accepted));
    expect(find.text('Detail Pesanan'), findsOneWidget);
    expect(find.text('Batalkan'), findsNothing);
  });

  test('queue: today, plus older orders that still need work', () {
    final old = DateTime.now().subtract(const Duration(days: 2));
    expect(isInQueue(_order('1', OrderStatus.finished)), isTrue);
    expect(
      isInQueue(_order('2', OrderStatus.finished, createdAt: old)),
      isFalse,
    );
    expect(
      isInQueue(_order('3', OrderStatus.accepted, createdAt: old)),
      isTrue,
    );
    expect(isInProgress(OrderStatus.inTransit), isTrue);
  });
}
