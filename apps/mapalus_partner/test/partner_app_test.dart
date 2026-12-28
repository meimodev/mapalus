import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_partner/app/modules/home/orders/orders_controller.dart';
import 'package:mapalus_partner/app/modules/home/orders/orders_export_sheet.dart';
import 'package:mapalus_partner/app/modules/home/orders/orders_screen.dart';
import 'package:mapalus_partner/app/modules/home/products/product_detail_controller.dart';
import 'package:mapalus_partner/app/modules/home/products/product_detail_screen.dart';
import 'package:mapalus_partner/app/modules/mode_gate/mode_gate_screen.dart';
import 'package:mapalus_partner/app/modules/order_detail/widgets/widgets.dart';
import 'package:mapalus_partner/app/widgets/widgets.dart';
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
  String partnerId = 'warung',
  DateTime? createdAt,
}) => OrderApp(
  id: id,
  products: const [],
  partnerId: partnerId,
  partnerName: 'Toko Warung',
  status: status,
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
  List<OrderApp> past = [];
  GetOrdersRequest? asked;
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
  Future<List<OrderApp>> readOrders(GetOrdersRequest req) async {
    asked = req;
    return past;
  }

  @override
  Stream<OrderApp> readOrderDetailStream(String id) => Stream.value(detail!);
  @override
  Future<bool> claimOrder(String id) async {
    await _call('claim $id');
    return id != 'taken';
  }

  @override
  Future<OrderApp> acceptOrder(String id) => _call('accept $id');
  @override
  Future<OrderApp> rejectOrder(String id, String reason) =>
      _call('reject $id $reason');
  @override
  Future<OrderApp> cancelOrder(String id, [String reason = '']) =>
      _call('cancel $id $reason');
}

class _Output extends Fake implements ReportOutput {
  final shared = <String>[];

  @override
  Future<void> share(Uint8List file, String name) async => shared.add(name);
}

class _App extends Fake implements AppRepo {
  @override
  Future<BalanceSettings> getBalanceSettings() async =>
      const BalanceSettings(active: true);
}

class _Balances extends Fake implements BalanceRepo {
  final asked = <BalanceOwner>[];
  final entries = <BalanceEntry>[];

  @override
  Stream<BalanceView> watch(BalanceOwner owner) {
    asked.add(owner);
    return Stream.value((
      amount: entries.fold<double>(0, (sum, e) => sum + e.amount),
      entries: entries,
    ));
  }
}

BalanceEntry _entry(BalanceKind kind, double amount, {String note = ''}) =>
    BalanceEntry(
      id: '$kind$amount',
      kind: kind,
      amount: amount,
      note: note,
      createdAt: DateTime.now(),
    );

class _Products extends Fake implements ProductRepo {
  /// What the stock was changed from at each save, or null where it was left alone.
  final seenStocks = <int?>[];
  Product? saved;

  /// In the database, where orders lower it.
  int stock = 5;

  @override
  Future<List<String>> getCategories() async => [];
  @override
  Future<Product?> readProduct(String id) async => Product(
    id: id,
    name: 'Nasi',
    price: 1228000,
    stockCount: stock,
    weight: 400,
    unit: ProductUnit.serve,
    status: ProductStatus.available,
  );
  @override
  Future<Product> updateProduct(Product product, {int? seenStock}) async {
    seenStocks.add(seenStock);
    if (seenStock != null) {
      await setStock(product, product.stockCount, seenStock);
    }
    return saved = product.copyWith(stockCount: stock);
  }

  @override
  Future<Product> setStock(Product seen, int stockCount, [int? from]) async {
    if ((from ?? seen.stockCount) != stock) {
      throw AppException('stock_changed', detail: '$stock');
    }
    stock = stockCount;
    return seen.copyWith(stockCount: stockCount);
  }
}

class _Shops extends Fake implements PartnerRepo {
  final saved = <Partner>[];

  @override
  Future<Partner> setHours(Partner shop) async {
    saved.add(shop);
    return shop;
  }

  @override
  Stream<Partner?> watchPartner(String id) => fetchPartner(id).asStream();

  @override
  Future<Partner?> fetchPartner(String id) async => Partner(
    id: id,
    name: 'Toko Warung',
    location: const Location(
      latitude: 1.31,
      longitude: 124.91,
      place: 'Jl. Piere Tendean 5',
    ),
  );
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

class _Users extends Fake implements UserRepo {
  _Users(this.login);
  final _Session login;
  int deletions = 0;
  Object? refuse;
  bool loginStays = false;

  @override
  Future<void> deleteAccount() async {
    if (loginStays) {
      // As the real one: signed out by the time it throws.
      login.set(null);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      throw const AppException('login_not_removed');
    }
    if (refuse case final error?) throw error;
    deletions++;
    login.set(null);
  }

  @override
  Future<void> signOut() async => login.set(null);
}

void main() {
  useOfflineHttp();
  late _Drivers drivers;
  late _Orders orders;
  late _Balances balances;
  late _Session session;
  late _Users users;
  late _Shops shops;
  late _Output output;
  late ProviderContainer container;

  Future<void> start(
    WidgetTester tester,
    UserApp who, [
    PartnerMode? mode,
    List<BalanceEntry> entries = const [],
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
    balances = _Balances()..entries.addAll(entries);
    session = _Session(who);
    users = _Users(session);
    shops = _Shops();
    output = _Output();
    await tester.pumpWidget(
      ProviderScope(
        retry: retryNetwork,
        overrides: [
          currentSessionProvider.overrideWith(() => session),
          currentThemeModeProvider.overrideWithBuild(
            (_, _) => ThemeMode.system,
          ),
          driverRepoProvider.overrideWithValue(drivers),
          orderRepoProvider.overrideWithValue(orders),
          balanceRepoProvider.overrideWithValue(balances),
          appRepoProvider.overrideWithValue(_App()),
          userRepoProvider.overrideWithValue(users),
          partnerRepoProvider.overrideWithValue(shops),
          reportOutputProvider.overrideWithValue(output),
        ],
        child: ScreenUtilInit(
          designSize: kGoldenSurface,
          builder: (_, _) => Consumer(
            builder: (_, ref, _) => MaterialApp.router(
              theme: appDarkTheme,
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

  Future<void> openOrder(WidgetTester tester, OrderApp order) async {
    orders.detail = order;
    unawaited(
      container.read(appRouterProvider).push('/order-detail', extra: order.id),
    );
    await tester.pumpAndSettle();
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

  testWidgets('a courier claims only what the balance covers', (tester) async {
    await Jiffy.setLocale('id');
    await start(tester, _courier, PartnerMode.kurir, [
      _entry(BalanceKind.topUp, 50000),
      _entry(BalanceKind.claim, -33000),
    ]);
    drivers.live.add(
      Driver(
        id: 'kiki',
        name: 'Kiki',
        status: DriverStatus.approved,
        createdAt: DateTime.now(),
      ),
    );
    await tester.pumpAndSettle();
    orders.mine.add([]);
    orders.pool.add([
      const PoolOrder(
        id: 'mahal',
        partnerName: 'Toko Mahal',
        deliveryFee: 5000,
        amount: 33000,
      ),
      const PoolOrder(
        id: 'pas',
        partnerName: 'Toko Pas',
        deliveryFee: 5000,
        amount: 17000,
      ),
    ]);
    await tester.pumpAndSettle();
    expect(find.text('Rp. 17.000'), findsOneWidget);
    expect(find.text('Saldo kurang Rp. 16.000'), findsOneWidget);
    await tester.ensureVisible(find.text('Ambil'));
    await tester.tap(find.text('Ambil'));
    await tester.pumpAndSettle();
    expect(orders.calls, ['claim pas']);

    await tester.ensureVisible(find.text('Isi saldo'));
    await tester.tap(find.text('Isi saldo'));
    await tester.pumpAndSettle();
    expect(find.text('+Rp. 50.000'), findsOneWidget);
    expect(find.text('-Rp. 33.000'), findsOneWidget);
    expect(find.text('Isi saldo lewat WhatsApp'), findsOneWidget);
    expect(balances.asked.toSet(), {(driverId: 'kiki', partnerId: null)});
  });

  testWidgets('a shop sees what it earns, not what the customer pays', (
    tester,
  ) async {
    await start(tester, _merchant, PartnerMode.foodGroceries, [
      _entry(
        BalanceKind.correction,
        -5000,
        note: 'Refund',
      ).copyWith(orderNumber: 656231),
    ]);
    final order = _order('sale', OrderStatus.delivered).copyWith(
      products: const [
        ProductOrder(
          product: Product(id: 'n', name: 'Nasi', price: 15000),
          quantity: 2,
          totalPrice: 30000,
        ),
      ],
      serviceFee: 3000,
      commissionRate: 0.15,
      number: 656231,
      voucher: const Voucher(id: 'v', code: 'HEMAT10', discount: 0.1),
      totalAmount: 35000,
    );
    await openOrder(tester, order);
    expect(find.text('#656231'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Pendapatan toko'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Komisi Mapalus (15%)'), findsOneWidget);
    expect(find.text('- Rp 4.500'), findsOneWidget);
    expect(find.text('Rp 25.500'), findsOneWidget);
    expect(find.text('Rp 35.000'), findsNothing);
    await tester.scrollUntilVisible(
      find.text('HEMAT10'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('- Rp 3.000'), findsOneWidget); // not the rate, 0.1

    unawaited(container.read(appRouterProvider).push('/balance'));
    await tester.pumpAndSettle();
    expect(find.text('-Rp. 5.000'), findsNWidgets(2)); // a debt is not "-"
    expect(find.textContaining('#656231 · Refund'), findsOneWidget);
    expect(find.textContaining('setiap Senin'), findsOneWidget);
    expect(balances.asked.toSet(), {(driverId: null, partnerId: 'warung')});
  });

  testWidgets('every place that says to contact Mapalus opens WhatsApp', (
    tester,
  ) async {
    final opened = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/url_launcher'),
      (call) async {
        opened.add((call.arguments as Map)['url']);
        return true;
      },
    );
    await start(tester, _courier);
    await tester.tap(find.text('Hubungi admin'));
    await tester.tap(find.text('Kurir Pengantaran'));
    await tester.pumpAndSettle();
    drivers.live.add(
      Driver(
        id: 'kiki',
        name: 'Kiki',
        status: DriverStatus.suspended,
        createdAt: DateTime.now(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hubungi admin'));
    await tester.tap(find.byType(SettingsGearButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hubungi kami'));
    expect(opened, List.filled(3, 'https://wa.me/62881080088816'));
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

  testWidgets('intercity driving is hidden, also for who chose it before', (
    tester,
  ) async {
    await start(tester, _courier, PartnerMode.driver);
    expect(find.text('Kurir Pengantaran'), findsOneWidget);
    expect(find.text('Driver Antar Kota'), findsNothing);
  });

  testWidgets('the dashboard counts the new orders and leads to them', (
    tester,
  ) async {
    await Jiffy.setLocale('id');
    await start(tester, _merchant, PartnerMode.foodGroceries);
    orders.queue.add([]);
    await tester.pumpAndSettle();
    expect(find.text('Belum ada pesanan baru'), findsOneWidget);
    expect(find.text('0'), findsOneWidget); // today's orders, no badge

    orders.queue.add([
      // Newest first, as the repo gives them.
      _order('a', OrderStatus.placed),
      _order('b', OrderStatus.placed).copyWith(
        orderBy: const UserApp(id: 'ani', name: 'Ani', phone: ''),
      ),
      _order('c', OrderStatus.accepted),
    ]);
    await tester.pumpAndSettle();
    final badge = find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text('2'),
    );
    expect(badge, findsOneWidget);
    expect(find.text('2 pesanan baru'), findsOneWidget);
    expect(find.text('Terima'), findsNothing);

    await tester.tap(find.text('Lihat pesanan'));
    await tester.pumpAndSettle();
    expect(find.text('Terima'), findsNWidgets(2));
    expect(badge, findsOneWidget);
    final tabBadge = find.descendant(
      of: find.byType(OrdersScreen),
      matching: find.widgetWithText(Badge, '2'),
    );
    expect(tabBadge, findsOneWidget);
    // The longest wait on top.
    expect(
      tester.getTopLeft(find.text('Ani')).dy,
      lessThan(tester.getTopLeft(find.text('Budi')).dy),
    );

    orders.queue.add([_order('c', OrderStatus.accepted)]);
    await tester.pumpAndSettle();
    expect(badge, findsNothing);
    expect(tabBadge, findsNothing);
  });

  testWidgets('an order card says what to cook, and later where it is', (
    tester,
  ) async {
    await Jiffy.setLocale('id');
    await start(tester, _merchant, PartnerMode.foodGroceries);
    await tester.tap(find.byType(NavigationDestination).at(1));
    await tester.pump(); // still loading
    OrderApp order(String id, OrderStatus status) =>
        _order(id, status).copyWith(
          products: const [
            ProductOrder(
              product: Product(id: 'nasi', name: 'Nasi Cakalang', price: 20000),
              quantity: 3,
              totalPrice: 60000,
            ),
          ],
          note: 'Tanpa kemangi',
          driverName: status == OrderStatus.claimed ? 'Kiki' : '',
          cancelReason: 'Salah alamat',
        );
    orders.queue.add([
      order('a', OrderStatus.placed),
      order('b', OrderStatus.claimed),
      order('c', OrderStatus.canceled),
      order('d', OrderStatus.canceled).copyWith(pickedUpAt: DateTime.now()),
    ]);
    await tester.pumpAndSettle();
    expect(find.text('3×'), findsOneWidget);
    expect(find.text('Tanpa kemangi'), findsOneWidget);
    expect(find.text('Rp 60.000'), findsOneWidget);

    await tester.tap(find.text('Diproses 1'));
    await tester.pumpAndSettle();
    expect(find.text('3×'), findsOneWidget);
    expect(find.text('Kiki menuju toko'), findsOneWidget);

    await tester.tap(find.text('Selesai'));
    await tester.pumpAndSettle();
    expect(find.text('Dibatalkan · Salah alamat'), findsNWidgets(2));
    // Paid only for the one that a courier had picked up.
    expect(find.text('Rp 60.000'), findsOneWidget);
  });

  testWidgets('orders of chosen days and status go out as one PDF', (
    tester,
  ) async {
    await Jiffy.setLocale('id');
    await start(tester, _merchant, PartnerMode.foodGroceries);
    await tester.tap(find.byType(NavigationDestination).at(1));
    await tester.pump(); // still loading
    orders.queue.add([]);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ekspor'));
    await tester.pumpAndSettle();
    Future<void> share() => tester.runAsync(() async {
      await tester.tap(find.text('Bagikan PDF'));
      // Made in its own isolate, in real time.
      for (var i = 0; i < 100 && output.shared.isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
        await tester.pump();
        if (find.textContaining('Tidak ada pesanan').evaluate().isNotEmpty) {
          return;
        }
      }
    });

    orders.past = [_order('a', OrderStatus.rejected)];
    await tester.tap(find.text('Hari ini'));
    await tester.tap(find.text('Sampai & selesai'));
    await tester.pumpAndSettle();
    await share();
    expect(
      find.text('Tidak ada pesanan untuk periode dan status ini.'),
      findsOneWidget,
    );
    expect(output.shared, isEmpty);
    expect(orders.asked!.partnerId, _merchant.partnerId);
    expect(
      DateUtils.isSameDay(orders.asked!.dateRange!.start, DateTime.now()),
      isTrue,
    );

    orders.past = [_order('b', OrderStatus.finished), ...orders.past];
    await share();
    await tester.pumpAndSettle();
    expect(output.shared.single, startsWith('Pesanan Toko Warung '));
    expect(find.textContaining('Tidak ada pesanan untuk'), findsNothing);
  });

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
    expect(find.text('Antar sendiri'), findsNothing);
    await tester.tap(find.text('Terima & panggil kurir'));
    await tester.pumpAndSettle();
    expect(orders.calls, ['accept a']);
    expect(find.text('Terima & panggil kurir'), findsNothing);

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

  testWidgets('merchant rejects with a reason from the list, or writes one', (
    tester,
  ) async {
    await Jiffy.setLocale('id');
    await start(tester, _merchant, PartnerMode.kurir);
    final reject = find.widgetWithText(MButton, 'Tolak pesanan');
    bool canReject() => tester.widget<MButton>(reject).onPressed != null;

    await openOrder(tester, _order('a', OrderStatus.placed));
    await tester.tap(find.text('Tolak'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);
    expect(canReject(), isFalse);
    await tester.tap(find.text('Stok habis'));
    await tester.pumpAndSettle();
    await tester.tap(reject);
    await tester.pumpAndSettle();
    expect(orders.calls, ['reject a Stok habis']);
    expect(reject, findsNothing);

    await tester.tap(find.text('Tolak'));
    await tester.pumpAndSettle();
    tester.view.viewInsets = FakeViewPadding(
      bottom: 320 * tester.view.devicePixelRatio, // the keyboard
    );
    addTearDown(tester.view.resetViewInsets);
    await tester.tap(find.text('Lainnya'));
    await tester.pumpAndSettle();
    expect(canReject(), isFalse);
    await tester.enterText(find.byType(TextField), ' Listrik padam ');
    await tester.pumpAndSettle();
    await tester.tap(reject);
    await tester.pumpAndSettle();
    expect(orders.calls.last, 'reject a Listrik padam');
  });

  test('only a changed stock is saved, as orders lower it meanwhile', () async {
    final products = _Products();
    final container = ProviderContainer(
      overrides: [
        currentSessionProvider.overrideWith(() => _Session(_merchant)),
        productRepoProvider.overrideWithValue(products),
      ],
    );
    addTearDown(container.dispose);
    final provider = productDetailProvider('nasi');
    container.listen(provider, (_, _) {});
    await container.read(provider.future);
    final form = container.read(provider.notifier);
    form.updateField(price: 2);
    await form.save();
    form.updateField(stockCount: 9);
    await form.save();
    form.updateField(price: 3);
    await form.save();
    expect(products.seenStocks, [null, 5, null]);
  });

  group('product screen', () {
    late _Products products;

    Future<void> open(WidgetTester tester, String? id) async {
      products = _Products();
      await setGoldenSurface(tester);
      final box = await Hive.openBox<String>(
        partnerModeBox,
        bytes: Uint8List(0),
      );
      addTearDown(box.close);
      await box.put(_merchant.id, PartnerMode.foodGroceries.name);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentSessionProvider.overrideWith(() => _Session(_merchant)),
            productRepoProvider.overrideWithValue(products),
          ],
          child: goldenApp(ProductDetailScreen(productId: id)),
        ),
      );
      await tester.pumpAndSettle();
    }

    Finder field(String label) => find.descendant(
      of: find.widgetWithText(MField, label),
      matching: find.byType(TextField),
    );

    testWidgets('a price shows dots while typed, and saving shows it', (
      tester,
    ) async {
      await open(tester, 'nasi');
      expect(find.textContaining('Rp 1.228.000'), findsOneWidget);

      await tester.tap(find.text('Ubah produk'));
      await tester.pumpAndSettle();
      final price = field('Harga per porsi');
      await tester.ensureVisible(price);
      await tester.enterText(price, '25000');
      expect(tester.widget<TextField>(price).controller!.text, '25.000');
      await tester.tap(find.text('Simpan perubahan'));
      await tester.pumpAndSettle();
      expect(products.saved?.price, 25000);
      expect(find.textContaining('Rp 25.000'), findsOneWidget);
      expect(find.text('Perubahan disimpan.'), findsOneWidget);
    });

    testWidgets('a dot in the price can be deleted past', (tester) async {
      await open(tester, 'nasi');
      await tester.tap(find.text('Ubah produk'));
      await tester.pumpAndSettle();
      final price = field('Harga per porsi');
      await tester.ensureVisible(price);
      await tester.tap(price);
      // Backspace right of "1.228".
      tester.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: '1.22.000',
          selection: TextSelection.collapsed(offset: 4),
        ),
      );
      await tester.pump();
      final value = tester.widget<TextField>(price).controller!.value;
      expect(value.text, '122.000');
      expect(value.selection.baseOffset, 3);
    });

    testWidgets('leaving a changed form asks first and keeps nothing', (
      tester,
    ) async {
      await open(tester, 'nasi');
      await tester.tap(find.text('Ubah produk'));
      await tester.pumpAndSettle();
      await tester.enterText(field('Nama produk'), 'Bubur');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lanjut mengisi'));
      await tester.pumpAndSettle();
      expect(find.text('Bubur'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Buang'));
      await tester.pumpAndSettle();
      expect(find.text('Nasi'), findsOneWidget);
      expect(products.saved, isNull);

      // Nothing changed: no question.
      await tester.tap(find.text('Ubah produk'));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Ubah produk'), findsOneWidget);
      expect(find.text('Simpan perubahan'), findsNothing);
    });

    testWidgets('the switch takes a product off sale, leaving its stock', (
      tester,
    ) async {
      await open(tester, 'nasi');
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(products.saved?.status, ProductStatus.unavailable);
      expect(products.seenStocks, [null]);
      expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
    });

    testWidgets('the stock alone changes in its sheet, not over an order', (
      tester,
    ) async {
      await open(tester, 'nasi');
      await tester.tap(find.text('Ubah stok'));
      await tester.pumpAndSettle();
      final save = find.widgetWithText(MButton, 'Simpan stok');
      expect(tester.widget<MButton>(save).onPressed, isNull);
      await tester.tap(find.byTooltip('Tambah satu'));
      await tester.tap(find.byTooltip('Tambah satu'));
      await tester.tap(find.byTooltip('Kurangi satu'));
      await tester.pump();
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(products.stock, 6);
      expect(products.saved, isNull);
      expect(find.text('Stok disimpan.'), findsOneWidget);
      expect(find.text('6'), findsOneWidget);

      // Two are ordered while the shop types.
      await tester.tap(find.text('Ubah stok'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(TextField));
      await tester.pump();
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.selection,
        const TextSelection(baseOffset: 0, extentOffset: 1),
      );
      await tester.enterText(find.byType(TextField), '30');
      products.stock = 4;
      await tester.pump();
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(products.stock, 4);
      expect(find.textContaining('Stok baru saja berubah'), findsOneWidget);
      expect(find.text('Sekarang 4'), findsOneWidget);
      expect(find.text('30'), findsOneWidget);

      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(products.stock, 30);
      expect(find.text('Simpan stok'), findsNothing);
    });

    testWidgets('the form does not save a stock over an order either', (
      tester,
    ) async {
      await open(tester, 'nasi');
      await tester.tap(find.text('Ubah produk'));
      await tester.pumpAndSettle();
      final stock = field('Jumlah yang bisa dijual');
      await tester.enterText(field('Nama produk'), 'Bubur');
      await tester.enterText(stock, '30');
      products.stock = 4;
      await tester.tap(find.text('Simpan perubahan'));
      await tester.pumpAndSettle();
      expect(products.saved, isNull);
      expect(products.stock, 4);
      expect(find.textContaining('berubah jadi 4'), findsOneWidget);
      expect(tester.widget<TextField>(stock).controller!.text, '30');

      await tester.tap(find.text('Simpan perubahan'));
      await tester.pumpAndSettle();
      expect(products.stock, 30);
      expect(products.saved?.name, 'Bubur');

      // The message lies over the form's button for a moment.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      // Another field alone leaves the stock to the orders.
      await tester.tap(find.text('Ubah produk'));
      await tester.pumpAndSettle();
      await tester.enterText(field('Nama produk'), 'Bubur Manado');
      products.stock = 28;
      await tester.tap(find.text('Simpan perubahan'));
      await tester.pumpAndSettle();
      expect(products.seenStocks, [5, 4, null]);
      expect(products.stock, 28);
      expect(find.text('28'), findsOneWidget);
    });

    testWidgets('a new product says what is missing', (tester) async {
      await open(tester, null);
      await tester.tap(find.widgetWithText(MButton, 'Tambah produk'));
      await tester.pumpAndSettle();
      expect(find.text('Isi nama produk.'), findsOneWidget);
      expect(find.text('Isi harga produk.'), findsOneWidget);
      expect(find.text('Isi berat produk.'), findsOneWidget);

      // The weight alone still blocks it.
      await tester.enterText(field('Nama produk'), 'Bubur');
      await tester.enterText(field('Harga per porsi'), '15000');
      await tester.tap(find.widgetWithText(MButton, 'Tambah produk'));
      await tester.pumpAndSettle();
      expect(find.text('Isi harga produk.'), findsNothing);
      expect(find.text('Isi berat produk.'), findsOneWidget);
      expect(find.byType(ProductDetailScreen), findsOneWidget);

      // Laundry has no stock, and a kilogram needs no weight.
      expect(field('Jumlah yang bisa dijual'), findsOneWidget);
      await tester.ensureVisible(find.text('Laundri'));
      await tester.tap(find.text('Laundri'));
      final kilogram = find.text('Kilogram');
      await tester.ensureVisible(kilogram);
      await tester.tap(kilogram);
      await tester.pumpAndSettle();
      expect(field('Jumlah yang bisa dijual'), findsNothing);
      expect(find.text('Isi berat produk.'), findsNothing);
      expect(find.text('Harga per kilogram'), findsOneWidget);
    });
  });

  testWidgets('delete account: asks first, says why not, then signs out', (
    tester,
  ) async {
    Future<void> openSheet() async {
      await tester.tap(find.byType(SettingsGearButton));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hapus akun'));
      await tester.pumpAndSettle();
    }

    Future<void> confirm() async {
      await tester.tap(find.text('Hapus permanen'));
      await tester.pumpAndSettle(const Duration(milliseconds: 100));
    }

    await start(tester, _merchant, PartnerMode.kurir);
    await openSheet();
    expect(find.textContaining('berhenti menerima pesanan'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();
    expect(users.deletions, 0);

    users.refuse = const AppException('active_order');
    await tester.tap(find.text('Hapus akun'));
    await tester.pumpAndSettle();
    await confirm();
    expect(find.textContaining('Masih ada pesanan'), findsOneWidget);
    expect(find.text('Hapus akun'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 5));

    users.refuse = const AppException('login_again');
    await tester.tap(find.text('Hapus akun'));
    await tester.pumpAndSettle();
    await confirm();
    expect(find.byType(SignInScreen), findsOneWidget);
    expect(find.textContaining('masuk ulang'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 5));

    // Signed in again, now without a shop.
    users.refuse = null;
    session.set(_courier.copyWith(id: 'mia'));
    await tester.pumpAndSettle();
    await openSheet();
    expect(find.textContaining('berhenti menerima pesanan'), findsNothing);
    await confirm();
    expect(users.deletions, 1);
    expect(find.byType(SignInScreen), findsOneWidget);
    expect(find.text('Hapus permanen'), findsNothing);

    users.loginStays = true;
    session.set(_courier.copyWith(id: 'mia'));
    await tester.pumpAndSettle();
    await openSheet();
    await confirm();
    expect(find.byType(SignInScreen), findsOneWidget);
    expect(find.text('Hapus permanen'), findsNothing);
    expect(find.textContaining('Data akun sudah dihapus'), findsOneWidget);
  });

  testWidgets('a courier sees where to go and what to collect', (tester) async {
    await Jiffy.setLocale('id');
    final now = DateTime.now();
    final order = _order('d', OrderStatus.claimed).copyWith(
      driverId: 'kiki',
      totalAmount: 36500,
      delivery: OrderDelivery(
        id: 'd',
        orderId: 'd',
        weight: 700,
        price: 5000,
        distance: 1.2,
        status: DeliveryStatus.placed,
        selectedTime: DeliveryTimeConfig.fallback().toDeliveryTimes().first,
        selectedDate: now,
        lastUpdate: now,
        destination: const Location(
          latitude: 1.302,
          longitude: 124.9031,
          place: '1.3020, 124.9031',
          detail: 'Pagar biru',
        ),
      ),
    );
    await start(tester, _courier, PartnerMode.kurir);
    drivers.live.add(
      Driver(
        id: 'kiki',
        name: 'Kiki',
        phone: '+6281234567890',
        status: DriverStatus.approved,
        createdAt: now,
      ),
    );
    await tester.pumpAndSettle();
    orders.pool.add([]);
    orders.mine.add([order]);
    await tester.pumpAndSettle();
    expect(find.textContaining('Ambil di Jl. Piere Tendean 5'), findsOneWidget);
    expect(
      find.textContaining('Antar ke 1.3020, 124.9031 · Pagar biru'),
      findsOneWidget,
    );
    expect(
      find.textContaining('Tagih Rp. 36.500 (tunai atau transfer)'),
      findsOneWidget,
    );

    orders.detail = order;
    await tester.tap(find.text('Lihat alamat & peta'));
    await tester.pumpAndSettle();
    String? opened;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/url_launcher'),
      (call) async {
        opened = (call.arguments as Map)['url'] as String?;
        return true;
      },
    );
    Future<void> openMapIn(String section) async {
      final button = find.descendant(
        of: find.widgetWithText(OrderSectionCard, section),
        matching: find.byTooltip('Buka di peta'),
      );
      // Built only once scrolled near, so twice: into being, then fully on screen.
      await tester.dragUntilVisible(
        button,
        find.byType(ListView).last,
        const Offset(0, -200),
      );
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
    }

    const map = 'https://www.google.com/maps/search/?api=1&query=';
    await openMapIn('AMBIL DI TOKO WARUNG');
    expect(opened, '${map}1.31%2C124.91');
    await openMapIn('PENGIRIMAN');
    expect(opened, '${map}1.302%2C124.9031');

    // The shop itself needs no directions to its own door.
    session.set(_merchant);
    await tester.pumpAndSettle();
    await openOrder(tester, order);
    expect(find.text('AMBIL DI TOKO WARUNG'), findsNothing);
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

  testWidgets('a time picked just before "Simpan" is saved', (tester) async {
    await start(tester, _merchant, PartnerMode.foodGroceries);
    orders.queue.add(const []);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Jam operasional'));
    await tester.pumpAndSettle();
    expect(find.text('Belum diatur'), findsOneWidget);

    await tester.tap(find.text('Jam biasa'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('22:00'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.keyboard_outlined));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '02');
    await tester.tap(find.text('Pilih'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Tutup jam 02:00 keesokan harinya.'), findsOneWidget);
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    final shop = shops.saved.single;
    expect((shop.openHour, shop.closeHour), ('08:00', '02:00'));

    // A day of its own leaves the usual hours alone.
    await tester.ensureVisible(find.text('Minggu'));
    await tester.tap(find.text('Minggu'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Switch));
    await tester.pump();
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(shops.saved.last.dayHours, {7: null});
    expect(shops.saved.last.openHour, '');
  });
}
