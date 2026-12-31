import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_flutter_commons/testing.dart';
import 'package:mapalus_partner/app/modules/balance/balance.dart';
import 'package:mapalus_partner/app/modules/home/home.dart';
import 'package:mapalus_partner/app/modules/kurir/kurir.dart';
import 'package:mapalus_partner/app/modules/kurir/tabs/duty_button.dart';
import 'package:mapalus_partner/app/modules/mode_gate/mode_gate_screen.dart';
import 'package:mapalus_partner/app/modules/order_alarm/order_alarm.dart';
import 'package:mapalus_partner/app/modules/order_detail/order_detail_screen.dart';
import 'package:mapalus_partner/app/modules/settings/settings_screen.dart';
import 'package:mapalus_partner/app/modules/settings/shop_profile_screen.dart';
import 'package:mapalus_partner/app/modules/shop_hours/shop_hours_screen.dart';

import 'golden/golden_harness.dart';

final _now = DateTime(2026, 1, 1, 9);
const _customer = UserApp(
  id: 'maria',
  name: 'Maria Magdalena Wowiling',
  phone: '+6281212341234',
);
const _merchant = UserApp(
  id: 'mia',
  name: 'Mia Christina Rumengan',
  phone: '+6281200000000',
  partnerId: 'warung',
);
const _courier = UserApp(
  id: 'Xk3QvB9wZr7TnLm2YcHd5PsGa8Ue', // as long as a real one
  name: 'Stevanus Lumentut',
  phone: '+6281234567890',
);

OrderApp _order(OrderStatus status) => OrderApp(
  id: status.name,
  number: 656231,
  partnerId: 'warung',
  partnerName: 'Rumah Makan Tinutuan Wakeke',
  products: [
    for (final (name, price) in [
      ('Nasi Kuning Cakalang Suwir', 28000.0),
      ('Klappertaart Panggang Kenari', 122000.0),
    ])
      ProductOrder(
        product: Product(id: name, name: name, price: price),
        quantity: 2,
        totalPrice: price * 2,
      ),
  ],
  status: status,
  lastUpdate: _now,
  createdAt: _now,
  totalAmount: 312500,
  deliveryFee: 12500,
  serviceFee: 3000,
  commissionRate: 0.15,
  courierCut: 300000,
  note: 'Tolong jangan pedas, dan bungkus terpisah',
  driverId: status == OrderStatus.placed ? '' : _courier.id,
  driverName: status == OrderStatus.placed ? '' : _courier.name,
  driverPhone: status == OrderStatus.placed ? '' : _courier.phone,
  orderBy: _customer,
  payment: Payment(
    id: 'bayar',
    orderId: status.name,
    method: PaymentMethod.cash,
    status: PaymentStatus.placed,
    lastUpdate: _now,
    amount: 312500,
    createdAt: _now,
  ),
  delivery: OrderDelivery(
    id: 'antar',
    orderId: status.name,
    weight: 1,
    price: 12500,
    distance: 1,
    status: DeliveryStatus.values.first,
    selectedTime: DeliveryTime(
      id: 'pagi',
      available: true,
      discount: 0,
      name: DeliveryTimeName.morning,
      start: _now,
      end: _now,
    ),
    selectedDate: _now,
    lastUpdate: _now,
    destination: const Location(
      latitude: 1.48,
      longitude: 124.85,
      place: 'Jalan Sam Ratulangi, Wenang Utara',
      detail: 'Pagar biru di sebelah gereja',
    ),
  ),
);

class _Orders extends Fake implements OrderRepo {
  static bool pickingUp = false;
  @override
  Stream<List<OrderApp>> readOrdersStream(GetOrdersRequest req) =>
      readShopQueueStream(req.partnerId!);
  @override
  Stream<List<OrderApp>> readShopQueueStream(String partnerId) => Stream.value([
    _order(OrderStatus.placed),
    _order(OrderStatus.accepted),
    _order(OrderStatus.delivered),
  ]);
  @override
  Stream<OrderApp> readOrderDetailStream(String id) {
    final order = _order(
      OrderStatus.values.firstWhere((s) => id.startsWith(s.name)),
    );
    if (!id.endsWith('sekarang')) return Stream.value(order);
    final now = DeliveryTimeConfig.fallback().toDeliveryTimes().first;
    return Stream.value(
      order.copyWith(delivery: order.delivery!.copyWith(selectedTime: now)),
    );
  }

  @override
  Stream<List<PoolOrder>> readDriverPoolStream() => Stream.value(_pool);
  @override
  Future<List<PoolOrder>> readDriverPool() async => _pool;
  static List<PoolOrder> get _pool => [
    for (final (id, amount) in const [
      ('sekarang', 300000.0),
      ('antrean', 300000.0),
      ('mahal', 1300000.0),
    ])
      PoolOrder(
        id: id,
        partnerName: 'Rumah Makan Tinutuan Wakeke',
        number: 647978,
        partnerLocation: const Location(
          latitude: 1.47,
          longitude: 124.84,
          place: 'Jalan Piere Tendean 5, Wenang Selatan',
          detail: 'Sebelah apotek',
        ),
        products: _order(OrderStatus.accepted).products,
        weight: 1200,
        total: amount + 12500,
        distance: 12.4,
        deliveryFee: 12500,
        amount: amount,
        selectedTime: id == 'sekarang'
            ? DeliveryTimeConfig.fallback().toDeliveryTimes().first
            : _order(OrderStatus.accepted).delivery!.selectedTime,
        selectedDate: _now,
        readyAt: _now,
        due: id == 'sekarang',
        joins: id == 'sekarang' ? 647977 : null,
      ),
  ];
  @override
  Stream<List<OrderApp>> readDriverOrdersStream(String id) => Stream.value([
    _order(OrderStatus.claimed),
    if (!pickingUp) _order(OrderStatus.inTransit),
    _order(OrderStatus.finished),
  ]);
  @override
  Future<CourierHistory> readCourierHistory({required int limit}) async => (
    earned: 12500.0,
    delivered: 1,
    days: {DateUtils.dateOnly(_now): 12500.0},
    trips: [
      _order(OrderStatus.finished),
      _order(
        OrderStatus.canceled,
      ).copyWith(cancelReason: 'Pelanggan tidak bisa dihubungi'),
    ],
  );
}

class _Products extends Fake implements ProductRepo {
  static const _dish = Product(
    id: 'nasi',
    partnerId: 'warung',
    name: 'Nasi Kuning Cakalang Suwir',
    description: 'Nasi kuning dengan cakalang suwir dan sambal',
    category: 'Khas Manado',
    price: 1228000,
    stockCount: 125,
    type: ProductType.food,
    status: ProductStatus.available,
  );
  @override
  Stream<List<Product>> readProductsStream(GetProductRequest req) =>
      Stream.value([
        _dish,
        _dish.copyWith(
          id: 'habis',
          stockCount: 0,
          status: ProductStatus.unavailable,
        ),
      ]);
  @override
  Future<List<String>> getCategories() async => [
    'Khas Manado',
    'Kue & jajanan',
  ];
  @override
  Future<Product?> readProduct(String id) async => _dish;
}

class _App extends Fake implements AppRepo {
  @override
  Future<BalanceSettings> getBalanceSettings() async => const BalanceSettings(
    active: true,
    bank: 'Bank SulutGo',
    accountNumber: '01234567890123',
    accountOwner: 'PT Mapalus Karya Bersama',
  );
}

class _Balances extends Fake implements BalanceRepo {
  _Balances(this.withdrawal, this.topUp);
  final WithdrawalStatus? withdrawal;
  final TopUpStatus? topUp;
  @override
  Stream<List<TopUp>> watchTopUps({
    BalanceOwner? owner,
    List<TopUpStatus> statuses = TopUpStatus.values,
    int limit = 0,
  }) => Stream.value([
    if (topUp case final status?)
      TopUp(
        id: 't',
        driverId: owner!.driverId,
        partnerId: owner.partnerId,
        amount: 1000000,
        status: status,
        reason: 'Uang yang masuk Rp 50.000. Kirim ulang dengan jumlah itu',
        createdAt: _now,
      ),
  ]);

  @override
  Stream<List<Withdrawal>> watchWithdrawals({
    BalanceOwner? owner,
    List<WithdrawalStatus> statuses = WithdrawalStatus.values,
    int limit = 0,
  }) => Stream.value([
    if (withdrawal case final status?)
      Withdrawal(
        id: 'w',
        driverId: owner!.driverId,
        partnerId: owner.partnerId,
        amount: 912500,
        bank: 'Bank SulutGo',
        accountNumber: '01234567890123',
        accountOwner: 'Stevanus Christian Lumentut',
        status: status,
        reference: 'FT26365ABCDEF',
        reason: 'Nama rekening berbeda dari nama kurir',
        createdAt: _now,
      ),
  ]);

  @override
  Stream<BalanceView> watch(BalanceOwner owner, {int limit = 100}) =>
      Stream.value((
        amount: 912500,
        entries: [
          for (final kind in BalanceKind.values)
            BalanceEntry(
              id: kind.name,
              kind: kind,
              amount: kind == BalanceKind.payout ? -1000000 : 1000000,
              orderId: 'e1000000-0000-0000-0000-000000000000',
              note: 'Refund pesanan yang tidak sesuai',
              createdAt: _now,
            ),
        ],
      ));
}

class _Shops extends Fake implements PartnerRepo {
  @override
  Stream<Partner?> watchPartner(String id) => fetchPartner(id).asStream();
  @override
  Future<Partner?> fetchPartner(String id) async => Partner(
    id: id,
    name: 'Rumah Makan Tinutuan Wakeke',
    phone: '+6281200000000',
    // Around the clock, so the images are the same at any hour.
    openHour: '00:00',
    closeHour: '00:00',
    category: 'Makanan',
    location: const Location(
      latitude: 1.31,
      longitude: 124.91,
      place: 'Jalan Piere Tendean 5, Wenang Selatan',
    ),
  );
}

class _Drivers extends Fake implements DriverRepo {
  _Drivers(this.status);
  final DriverStatus? status;
  @override
  Stream<Driver?> watchDriver(String id) => Stream.value(
    status == null
        ? null
        : Driver(
            id: id,
            name: _courier.name,
            vehicle: 'Honda Beat',
            plate: 'DB 1234 XY',
            status: status!,
            createdAt: _now,
          ),
  );
}

class _Session extends CurrentSession {
  _Session(this.user);
  final UserApp? user;
  @override
  Session build() => Session(
    user == null ? SessionStatus.guest : SessionStatus.signedIn,
    user: user,
    account: switch (user) {
      final user? => AuthAccount(uid: user.id, phone: user.phone),
      null => null,
    },
  );
}

class _Auth extends Fake implements AuthRepo {
  @override
  Duration get codeWait => Duration.zero;
}

class _Push extends Fake implements PushService {
  @override
  Future<void> stopAlarm() async {}
}

class _Users extends Fake implements UserRepo {
  @override
  Session get session => const Session(SessionStatus.guest);
  @override
  Stream<Session> get sessionStream => const Stream.empty();
}

typedef _Case = ({
  UserApp? user,
  Widget screen,
  DriverStatus? driver,
  String? tap,
  WithdrawalStatus? withdrawal,
  TopUpStatus? topUp,
});

_Case _as(
  UserApp? user,
  Widget screen, {
  DriverStatus? driver = DriverStatus.approved,
  String? tap,
  WithdrawalStatus? withdrawal,
  TopUpStatus? topUp,
}) => (
  user: user,
  screen: screen,
  driver: driver,
  tap: tap,
  withdrawal: withdrawal,
  topUp: topUp,
);

// Not pumpAndSettle: a loading shimmer never stops.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Shows the screen of [c] with the fakes above and the app's own fonts.
Future<void> _pumpCase(WidgetTester tester, _Case c) async {
  final box = await Hive.openBox<String>(
    partnerModeBox,
    bytes: Uint8List(0), // in memory
  );
  addTearDown(box.close);
  if (c.user case final user?) {
    final mode = user == _courier
        ? PartnerMode.kurir
        : PartnerMode.foodGroceries;
    await box.put(user.id, mode.name);
  }
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentSessionProvider.overrideWith(() => _Session(c.user)),
        authRepoProvider.overrideWithValue(_Auth()),
        currentThemeModeProvider.overrideWithBuild((_, _) => ThemeMode.system),
        userRepoProvider.overrideWithValue(_Users()),
        pushServiceProvider.overrideWithValue(_Push()),
        orderRepoProvider.overrideWithValue(_Orders()),
        balanceRepoProvider.overrideWithValue(_Balances(c.withdrawal, c.topUp)),
        appRepoProvider.overrideWithValue(_App()),
        productRepoProvider.overrideWithValue(_Products()),
        partnerRepoProvider.overrideWithValue(_Shops()),
        driverRepoProvider.overrideWithValue(_Drivers(c.driver)),
      ],
      child: goldenApp(Material(child: c.screen)),
    ),
  );
  // Measures the real letters, not the test font.
  await loadGoldenFonts(tester, settle: false);
  await _settle(tester);
  if (c.tap case final label?) {
    await tester.ensureVisible(find.text(label).first);
    await tester.pump();
    await tester.tap(find.text(label).first);
    await _settle(tester);
  }
}

/// Each screen with the largest text that `main.dart` allows. Intercity driving is left out,
/// because nobody can open it yet.
void main() {
  useOfflineHttp();
  setUpAll(() => Jiffy.setLocale('id'));

  const placed = OrderDetailScreen(orderId: 'placed');
  const kurir = KurirDashboardScreen();
  final cases = <String, _Case>{
    'signing': _as(
      null,
      const SignInScreen(
        title: 'Mapalus Partner',
        icon: Icons.storefront_rounded,
      ),
    ),
    'mode gate, merchant': _as(_merchant, const PartnerModeGateScreen()),
    'mode gate, courier': _as(_courier, const PartnerModeGateScreen()),
    'home': _as(_merchant, const HomeScreen()),
    'orders': _as(_merchant, const OrdersScreen()),
    'orders, export': _as(_merchant, const OrdersScreen(), tap: 'Ekspor'),
    'products': _as(_merchant, const ProductsScreen()),
    'product': _as(_merchant, const ProductDetailScreen(productId: 'nasi')),
    'product, stock': _as(
      _merchant,
      const ProductDetailScreen(productId: 'nasi'),
      tap: 'Ubah stok',
    ),
    'new product': _as(_merchant, const ProductDetailScreen()),
    'shop hours': _as(_merchant, const ShopHoursScreen()),
    'shop hours, a day': _as(_merchant, const ShopHoursScreen(), tap: 'Senin'),
    'settings, merchant': _as(_merchant, const SettingsScreen()),
    'shop profile': _as(_merchant, const ShopProfileScreen()),
    'settings, courier': _as(_courier, const SettingsScreen()),
    'light or dark': _as(_courier, const SettingsScreen(), tap: 'Tampilan'),
    'order, placed': _as(_merchant, placed),
    'order, accept': _as(_merchant, placed, tap: 'Terima Pesanan'),
    'order, reject': _as(_merchant, placed, tap: 'Tolak'),
    'order, accepted': _as(
      _merchant,
      const OrderDetailScreen(orderId: 'accepted'),
    ),
    'order, courier': _as(
      _courier,
      const OrderDetailScreen(orderId: 'claimed'),
    ),
    'courier, not registered': _as(_courier, kurir, driver: null),
    'courier, waiting': _as(_courier, kurir, driver: DriverStatus.pending),
    'courier, suspended': _as(_courier, kurir, driver: DriverStatus.suspended),
    'courier': _as(_courier, kurir),
    'courier, order alarm': _as(
      _courier,
      const OrderAlarmScreen(data: {'order_id': 'sekarang'}),
    ),
    'courier, duty': _as(
      _courier,
      const Scaffold(body: DutySheet(on: true)),
      driver: DriverStatus.approved,
    ),
    'order alarm': _as(
      _merchant,
      const OrderAlarmScreen(
        data: {'type': shopAlarmType, 'order_id': 'placed sekarang'},
      ),
    ),
    'courier, queue': _as(_courier, kurir, tap: 'Antrean'),
    'courier, history': _as(_courier, kurir, tap: 'Riwayat'),
    'courier, balance': _as(_courier, kurir, tap: 'Saldo'),
    'balance, courier': _as(_courier, const BalanceScreen()),
    'balance, shop': _as(_merchant, const BalanceScreen()),
    for (final status in WithdrawalStatus.values)
      'withdrawal, ${status.name}': _as(
        _courier,
        const BalanceScreen(),
        withdrawal: status,
      ),
    'withdrawal, on the dashboard': _as(
      _courier,
      kurir,
      withdrawal: WithdrawalStatus.paid,
    ),
    'withdrawal, on the shop dashboard': _as(
      _merchant,
      const DashboardScreen(),
      withdrawal: WithdrawalStatus.rejected,
    ),
    'withdrawal, shop': _as(
      _merchant,
      const BalanceScreen(),
      withdrawal: WithdrawalStatus.approved,
    ),
    'withdrawal, suspended': _as(
      _courier,
      kurir,
      driver: DriverStatus.suspended,
      withdrawal: WithdrawalStatus.paid,
    ),
    for (final status in TopUpStatus.values)
      'top-up, ${status.name}': _as(
        _courier,
        const BalanceScreen(),
        topUp: status,
      ),
    'top-up, on the dashboard': _as(
      _courier,
      kurir,
      topUp: TopUpStatus.rejected,
    ),
    'top-up, shop': _as(
      _merchant,
      const BalanceScreen(),
      topUp: TopUpStatus.pending,
    ),
    'top-up, on the shop dashboard': _as(
      _merchant,
      const DashboardScreen(),
      topUp: TopUpStatus.rejected,
    ),
    'top up': _as(_courier, const BalanceScreen(), tap: 'Isi saldo'),
    'withdraw, first time': _as(
      _courier,
      const BalanceScreen(),
      tap: 'Tarik saldo',
    ),
    'withdraw, again': _as(
      _courier,
      const BalanceScreen(),
      tap: 'Tarik saldo',
      withdrawal: WithdrawalStatus.paid,
    ),
    'courier sign-up': _as(_courier, const KurirOnboardingScreen()),
  };

  for (final MapEntry(key: name, value: c) in cases.entries) {
    for (final size in const [Size(360, 800), Size(320, 568)]) {
      testWidgets('$name fits large text, ${size.width.toInt()} wide', (
        tester,
      ) async {
        await setGoldenSurface(tester, surfaceSize: size);
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await _pumpCase(tester, c);
        expect(tester.takeException(), isNull);
        expect(find.byType(MLoading), findsNothing);

        // Lists build what is below only once it is scrolled to.
        final list = find.byWidgetPredicate(
          (widget) => widget is Scrollable && widget.axis == Axis.vertical,
        );
        if (list.evaluate().isNotEmpty) {
          await tester.drag(
            list.first,
            const Offset(0, -3000),
            warnIfMissed: false, // under a sheet
          );
          await _settle(tester);
          expect(tester.takeException(), isNull);
        }
      });
    }
  }

  // The tallest first card: both stops still to come.
  testWidgets('a courier ends the step without scrolling', (tester) async {
    _Orders.pickingUp = true;
    addTearDown(() => _Orders.pickingUp = false);
    await setGoldenSurface(tester);
    await _pumpCase(tester, cases['courier']!);
    expect(
      tester.getBottomLeft(find.text('Sudah diambil')).dy,
      lessThan(tester.getTopLeft(find.byType(NavigationBar)).dy),
    );
  });

  for (final (name, file) in const [
    ('order, courier', 'order_detail_screen'),
    ('courier', 'kurir_dashboard_screen'),
    ('courier, order alarm', 'kurir_order_alarm'),
    ('order alarm', 'shop_order_alarm'),
    ('courier, duty', 'kurir_duty_sheet'),
    ('courier, queue', 'kurir_queue_tab'),
    ('courier, history', 'kurir_history_tab'),
    ('withdrawal, pending', 'withdrawal_pending'),
    ('withdrawal, shop', 'withdrawal_shop'),
    ('withdrawal, on the shop dashboard', 'withdrawal_shop_dashboard'),
    ('withdrawal, on the dashboard', 'withdrawal_paid'),
    ('top-up, pending', 'top_up_pending'),
    ('top-up, on the shop dashboard', 'top_up_shop_dashboard'),
    ('top up', 'top_up_sheet'),
    ('withdraw, first time', 'withdraw_sheet'),
    ('withdraw, again', 'withdraw_sheet_again'),
    ('settings, merchant', 'settings_screen'),
    ('shop profile', 'shop_profile_screen'),
  ]) {
    testWidgets('$name as an image', (tester) async {
      await setGoldenSurface(tester);
      await _pumpCase(tester, cases[name]!);
      await expectGoldens(
        tester,
        find.byType(MaterialApp),
        'golden/goldens/$file',
      );
    });
  }
}
