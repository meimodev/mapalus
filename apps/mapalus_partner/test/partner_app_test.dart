import 'dart:async';
import 'dart:io';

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
import 'package:mapalus_partner/app/modules/kurir/kurir_controller.dart';
import 'package:mapalus_partner/app/modules/kurir/kurir_onboarding_screen.dart';
import 'package:mapalus_partner/app/modules/kurir/tabs/history_tab.dart';
import 'package:mapalus_partner/app/modules/mode_gate/mode_gate_screen.dart';
import 'package:mapalus_partner/app/modules/order_alarm/order_alarm.dart';
import 'package:mapalus_partner/app/modules/order_detail/order_detail_screen.dart';
import 'package:mapalus_partner/app/modules/order_detail/widgets/widgets.dart';
import 'package:mapalus_partner/app/widgets/widgets.dart';
import 'package:mapalus_partner/main.dart';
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

OrderDelivery _delivery(DateTime day, [int slot = 0]) => OrderDelivery(
  id: 'd',
  orderId: 'o',
  weight: 1,
  price: 5000,
  distance: 1,
  status: DeliveryStatus.values.first,
  selectedTime: DeliveryTimeConfig.fallback().toDeliveryTimes()[slot],
  selectedDate: day,
  lastUpdate: day,
  destination: const Location(place: 'Rumah'),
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
  Future<Driver> setOnDuty(bool on) async {
    if (refuse case final error?) throw error;
    final driver = Driver(
      id: 'kiki',
      name: 'Kiki',
      status: DriverStatus.approved,
      createdAt: DateTime.now(),
      onDuty: on,
    );
    live.add(driver);
    return driver;
  }

  final positions = <double>[];

  @override
  Future<void> setPosition(double latitude, double longitude) async {
    if (refuse case final error?) throw error;
    positions.add(latitude);
  }

  @override
  Future<Driver> register(Driver driver, Map<IdPhoto, File> photos) async {
    if (refuse case final error?) throw error;
    expect(photos.keys, IdPhoto.values);
    registered.add(driver);
    live.add(driver);
    return driver;
  }
}

class _Phone extends Fake implements LocationRepo {
  /// Made again for each time the phone is followed.
  late StreamController<Position> places;
  int asked = 0;
  bool followed = false;

  @override
  Stream<Position> follow({required String title, required String text}) {
    places = StreamController(
      onListen: () => followed = true,
      onCancel: () => followed = false,
    );
    return places.stream;
  }

  @override
  Future<bool> requestLocationPermission() async => ++asked > 0;
  @override
  Future<void> allow() async => asked++;

  void at(double latitude, DateTime time) => places.add(
    Position(
      latitude: latitude,
      longitude: 124.84,
      timestamp: time,
      accuracy: 0,
      altitude: 0,
      altitudeAccuracy: 0,
      heading: 0,
      headingAccuracy: 0,
      speed: 0,
      speedAccuracy: 0,
    ),
  );
}

class _Orders extends Fake implements OrderRepo {
  final pool = StreamController<List<PoolOrder>>();
  final mine = StreamController<List<OrderApp>>();
  final queue = StreamController<List<OrderApp>>.broadcast();
  OrderApp? detail;

  /// Of [detail], while it is open.
  final changes = StreamController<OrderApp>.broadcast();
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
  List<PoolOrder> poolNow = [];
  @override
  Future<List<PoolOrder>> readDriverPool() async => poolNow;
  @override
  Future<void> declineOrder(String id) => _call('decline $id');
  @override
  Stream<List<OrderApp>> readDriverOrdersStream(String id) => mine.stream;

  /// Every trip that is over, newest first.
  List<OrderApp> trips = [];
  int historyReads = 0;

  /// Answers like the database: a part of the trips, and sums of all of them.
  @override
  Future<CourierHistory> readCourierHistory({required int limit}) async {
    historyReads++;
    final days = <DateTime, double>{};
    for (final trip in trips.where(isDelivered)) {
      final day = DateUtils.dateOnly(deliveredTime(trip));
      days[day] = (days[day] ?? 0) + trip.deliveryFee;
    }
    return (
      earned: earningsOf(trips.where(isDelivered)),
      delivered: trips.where(isDelivered).length,
      days: days,
      trips: trips.take(limit).toList(),
    );
  }

  @override
  Stream<List<OrderApp>> readOrdersStream(GetOrdersRequest req) => queue.stream;
  @override
  Stream<List<OrderApp>> readShopQueueStream(String partnerId) => queue.stream;
  @override
  Future<List<OrderApp>> readOrders(GetOrdersRequest req) async {
    asked = req;
    return past;
  }

  @override
  Stream<OrderApp> readOrderDetailStream(String id) async* {
    yield detail!;
    yield* changes.stream;
  }

  @override
  Future<bool> claimOrder(String id) async {
    await _call('claim $id');
    return id != 'taken';
  }

  @override
  Future<OrderApp> markDelivered(String id) => _call('deliver $id');
  @override
  Future<OrderApp> acceptOrder(String id, {int? readyMinutes}) =>
      _call(['accept $id', ?readyMinutes].join(' '));
  @override
  Future<OrderApp> rejectOrder(String id, String reason) =>
      _call('reject $id $reason');
  @override
  Future<OrderApp> cancelOrder(String id, [String reason = '']) =>
      _call('cancel $id $reason');
}

class _Push extends Fake implements PushService {
  int stops = 0;
  bool allowed = true;

  /// A push arrives. Only with the whole app.
  late void Function(Map<String, dynamic> data) open;
  @override
  void followLogin(String app) {}
  @override
  Future<void> listen(void Function(Map<String, dynamic> data) onOpen) async =>
      open = onOpen;
  @override
  Future<bool> allowAlarm() async => allowed;
  @override
  Future<void> stopAlarm() async => stops++;
}

class _Output extends Fake implements ReportOutput {
  final shared = <String>[];

  @override
  Future<void> share(Uint8List file, String name) async => shared.add(name);
}

class _App extends Fake implements AppRepo {
  static const _on = BalanceSettings(
    active: true,
    bank: 'BCA',
    accountNumber: '9988776655',
    accountOwner: 'Mapalus',
  );
  static BalanceSettings settings = _on;

  /// For one test.
  static void use(BalanceSettings value) {
    settings = value;
    addTearDown(() => settings = _on);
  }

  @override
  Future<BalanceSettings> getBalanceSettings() async => settings;
}

const BalanceOwner _ofKiki = (driverId: 'kiki', partnerId: null);
const BalanceOwner _ofWarung = (driverId: null, partnerId: 'warung');

class _Balances extends Fake implements BalanceRepo {
  final asked = <BalanceOwner>[];
  final entries = <BalanceEntry>[];
  final _live = StreamController<List<Withdrawal>>.broadcast();
  Withdrawal? withdrawal;
  final requested = <(String, double, String, String, String, String?)>[];
  Object? refuse;

  /// The database tells the app how it stands now.
  void now(Withdrawal value) => _live.add([withdrawal = value]);

  @override
  Stream<List<Withdrawal>> watchWithdrawals({
    BalanceOwner? owner,
    List<WithdrawalStatus> statuses = WithdrawalStatus.values,
    int limit = 0,
  }) async* {
    expect(owner, anyOf(_ofKiki, _ofWarung));
    yield [?withdrawal];
    yield* _live.stream;
  }

  @override
  Future<void> requestWithdrawal(
    String id, {
    required double amount,
    required String bank,
    required String accountNumber,
    required String accountOwner,
    String? partnerId,
  }) async {
    requested.add((id, amount, bank, accountNumber, accountOwner, partnerId));
    if (refuse case final error?) throw error;
    entries.insert(
      0,
      BalanceEntry(
        id: 'w$id',
        kind: BalanceKind.withdrawal,
        amount: -amount,
        reference: id,
        createdAt: DateTime.now(),
      ),
    );
    now(
      Withdrawal(
        id: id,
        driverId: partnerId == null ? _courier.id : null,
        partnerId: partnerId,
        amount: amount,
        bank: bank,
        accountNumber: accountNumber,
        accountOwner: accountOwner,
        status: WithdrawalStatus.pending,
        createdAt: DateTime.now(),
      ),
    );
  }

  @override
  Future<void> markWithdrawalSeen(String id) async =>
      now(withdrawal!.copyWith(seen: true));

  final _liveTopUps = StreamController<List<TopUp>>.broadcast();
  TopUp? topUp;
  final sent = <(String, BalanceOwner, double)>[];

  /// As [now], for a top-up.
  void nowTopUp(TopUp value) => _liveTopUps.add([topUp = value]);

  @override
  Stream<List<TopUp>> watchTopUps({
    BalanceOwner? owner,
    List<TopUpStatus> statuses = TopUpStatus.values,
    int limit = 0,
  }) async* {
    expect(owner, anyOf(_ofKiki, _ofWarung));
    yield [?topUp];
    yield* _liveTopUps.stream;
  }

  @override
  Future<void> requestTopUp(
    String id, {
    required BalanceOwner owner,
    required double amount,
    required File proof,
  }) async {
    sent.add((id, owner, amount));
    if (refuse case final error?) throw error;
    nowTopUp(
      TopUp(
        id: id,
        driverId: owner.driverId,
        partnerId: owner.partnerId,
        amount: amount,
        status: TopUpStatus.pending,
        createdAt: DateTime.now(),
      ),
    );
  }

  @override
  Future<void> markTopUpSeen(String id) async =>
      nowTopUp(topUp!.copyWith(seen: true));

  @override
  Stream<BalanceView> watch(BalanceOwner owner, {int limit = 100}) async* {
    asked.add(owner);
    BalanceView view() => (
      amount: entries.fold<double>(0, (sum, e) => sum + e.amount),
      entries: entries.take(limit).toList(),
    );
    yield view();
    yield* _live.stream.map((_) => view());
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

  /// What the shop was turned to by hand, and why the next turn fails.
  bool? byHand;
  AppException? refuse;
  final _live = StreamController<Partner?>.broadcast();

  @override
  Future<Partner> setOpen(bool open) async {
    if (refuse case final refuse?) throw refuse;
    byHand = open;
    final shop = await fetchPartner('warung');
    _live.add(shop);
    return shop!;
  }

  Partner? edited;

  @override
  Future<Partner> updatePartner(UpdatePartnerRequest req) async =>
      edited = req.partner;

  @override
  Future<Partner> setHours(Partner shop) async {
    saved.add(shop);
    return shop;
  }

  @override
  Stream<Partner?> watchPartner(String id) async* {
    yield await fetchPartner(id);
    yield* _live.stream;
  }

  @override
  Future<Partner?> fetchPartner(String id) async => Partner(
    id: id,
    name: 'Toko Warung',
    openOverride: byHand,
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
  Session build() => Session(
    SessionStatus.signedIn,
    user: start,
    account: AuthAccount(uid: start.id, phone: start.phone),
  );
  void set(UserApp? user) => state = Session(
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
  late _Push push;
  late _Phone phone;
  late ProviderContainer container;

  /// With `main.dart`, which decides what a push opens.
  var wholeApp = false;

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
    push = _Push();
    phone = _Phone();
    await tester.pumpWidget(
      ProviderScope(
        retry: retryNetwork,
        overrides: [
          currentSessionProvider.overrideWith(() => session),
          currentThemeModeProvider.overrideWithBuild(
            (_, _) => ThemeMode.system,
          ),
          driverRepoProvider.overrideWithValue(drivers),
          locationRepoProvider.overrideWithValue(phone),
          orderRepoProvider.overrideWithValue(orders),
          balanceRepoProvider.overrideWithValue(balances),
          appRepoProvider.overrideWithValue(_App()),
          userRepoProvider.overrideWithValue(users),
          authRepoProvider.overrideWithValue(_Auth()),
          partnerRepoProvider.overrideWithValue(shops),
          reportOutputProvider.overrideWithValue(output),
          pushServiceProvider.overrideWithValue(push),
        ],
        child: wholeApp
            ? const MyApp()
            : ScreenUtilInit(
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

  testWidgets('a Google login verifies its phone to sign up as courier', (
    tester,
  ) async {
    await start(tester, _courier.copyWith(phone: ''), PartnerMode.kurir);
    unawaited(
      Navigator.of(tester.element(find.byType(Scaffold).first)).push(
        MaterialPageRoute<void>(builder: (_) => const KurirOnboardingScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Verifikasi nomor HP'), findsOneWidget);
    session.set(_courier);
    await tester.pumpAndSettle();
    expect(find.text('Verifikasi nomor HP'), findsNothing);
    expect(find.text(_courier.phone), findsOneWidget);
  });

  testWidgets('settings: the number can be changed, Google can be added', (
    tester,
  ) async {
    await start(tester, _courier, PartnerMode.kurir);
    await tester.tap(find.byType(SettingsGearButton));
    await tester.pumpAndSettle();
    expect(find.textContaining('jika nomor hilang'), findsOneWidget);
    await tester.tap(find.text('Nomor HP'));
    await tester.pumpAndSettle();
    expect(find.text('Ganti nomor HP'), findsOneWidget);
    expect(find.text('Nomor HP baru'), findsOneWidget);
  });

  testWidgets('without a shop: sign up as courier, then take an order', (
    tester,
  ) async {
    _App.use(const BalanceSettings());
    await start(tester, _courier);
    expect(find.text('Makanan & Minuman'), findsNothing);
    expect(find.text('Laundry'), findsNothing);

    await tester.tap(find.text('Kurir Pengantaran'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Daftar kurir'));
    await tester.pumpAndSettle();

    // The name comes from the profile, the phone from the login. The ID photos are still missing.
    final submit = find.widgetWithText(MButton, 'Daftar');
    Future<void> toSubmit() async {
      await tester.scrollUntilVisible(
        submit,
        200,
        scrollable: find
            .descendant(
              of: find.byType(KurirOnboardingScreen),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
    }

    for (final photo in IdPhoto.values) {
      await toSubmit();
      expect(tester.widget<MButton>(submit).onPressed, isNull);
      final field = find.byWidgetPredicate(
        (w) => w is PhotoField && w.name == photo.label,
        skipOffstage: false,
      );
      tester
          .widget<PhotoField>(field)
          .onPicked(File('assets/icons/icon-1024x1024.png'));
      await tester.pumpAndSettle();
    }
    await toSubmit();
    expect(tester.widget<MButton>(submit).onPressed, isNull);
    // Still missing: the bank account.
    for (final (label, text) in [
      ('Bank', 'BRI'),
      ('Nomor rekening', '5123-0100'),
      ('Nama pemilik rekening', 'Kiki Rumondor'),
    ]) {
      final field = find.widgetWithText(MField, label);
      await tester.scrollUntilVisible(
        field,
        -200,
        scrollable: find
            .descendant(
              of: find.byType(KurirOnboardingScreen),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.enterText(
        find.descendant(of: field, matching: find.byType(TextField)),
        text,
      );
      await tester.pumpAndSettle();
    }
    // A refusal must not look like success.
    drivers.refuse = const AppException('network');
    await toSubmit();
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(find.textContaining('Koneksi internet'), findsOneWidget);
    drivers.refuse = null;
    await tester.pump(
      const Duration(seconds: 5),
    ); // the message covers the button
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(MButton, 'Daftar'));
    await tester.pumpAndSettle();
    expect(drivers.registered.single.id, 'kiki');
    expect(drivers.registered.single.phone, '+6281234567890');
    expect(drivers.registered.single.bank, 'BRI');
    expect(drivers.registered.single.accountNumber, '51230100');
    expect(drivers.registered.single.accountOwner, 'Kiki Rumondor');
    expect(find.text('Menunggu verifikasi'), findsOneWidget);

    drivers.live.add(
      drivers.registered.single.copyWith(status: DriverStatus.approved),
    );
    orders.pool.addError(const AppException('network'));
    orders.mine.add([]);
    await tester.pumpAndSettle();
    expect(find.text('Belum ada pengantaran'), findsOneWidget);
    expect(find.text('Saldo'), findsNothing); // balances are not in use
    await tester.tap(find.text('Antrean'));
    await tester.pumpAndSettle();
    expect(find.text('Gagal memuat antrean'), findsOneWidget);
    expect(find.text('Belum ada pesanan di antrean'), findsNothing);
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

  testWidgets('the queue says what to carry, how far, and what to collect', (
    tester,
  ) async {
    await Jiffy.setLocale('id');
    await start(tester, _courier, PartnerMode.kurir);
    await drivers.setOnDuty(true);
    orders.mine.add([]);
    orders.pool.add([
      PoolOrder.fromJson({
        // As the database gives it.
        'id': 'nanti',
        'number': 385364,
        'partner_name': 'Dapur Mia',
        'partner_location': {
          'latitude': 1.4748,
          'longitude': 124.8421,
          'place': 'Jl. Sam Ratulangi 12',
          'detail': 'Sebelah apotek',
        },
        'distance': 2.4,
        'products': [
          for (final (name, quantity) in [
            ('Tinutuan', 2),
            ('Rica Segar', 0.5),
            ('Klappertaart', 1),
          ])
            {
              'product': {'name': name},
              'quantity': quantity,
            },
        ],
        'weight': 1200,
        'total': 80000,
        'delivery_fee': 9000,
        'amount': 71000,
        'selected_time': null,
        'selected_date': null,
      }),
      const PoolOrder(id: 'polos', partnerName: 'Toko', deliveryFee: 5000),
    ]);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Antrean'));
    await tester.pumpAndSettle();
    for (final text in [
      '#385364',
      'Rp. 9.000',
      'Jl. Sam Ratulangi 12',
      'Sebelah apotek',
      '2.4 km dari toko',
      'Bawaan · 1.2 Kg',
      '2× Tinutuan\n0.5× Rica Segar\n+1 produk lain',
      'Rp. 80.000',
      'Rp. 71.000',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    expect(find.byType(MapButton), findsOneWidget);
    // An order that lacks all this shows no empty rows.
    await tester.scrollUntilVisible(find.text('Toko'), 200);
    expect(find.text('Rp. 0'), findsNothing);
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
    expect(find.text('2 pesanan terjadwal'), findsOneWidget);
    expect(find.text('2'), findsOneWidget); // the badge on the tab
    await tester.tap(find.text('Lihat antrean'));
    await tester.pumpAndSettle();
    expect(find.text('Saldo kamu Rp. 17.000'), findsOneWidget);
    expect(find.text('Saldo kurang Rp. 16.000'), findsOneWidget);
    await tester.ensureVisible(find.text('Ambil'));
    await tester.tap(find.text('Ambil'));
    await tester.pumpAndSettle();
    expect(orders.calls, ['claim pas']);
    expect(find.text('Lihat antrean'), findsOneWidget); // back to the trips

    await tester.tap(find.text('Saldo'));
    await tester.pumpAndSettle();
    expect(find.text('Rp. 17.000'), findsOneWidget);
    await tester.tap(find.text('Antrean'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Isi saldo'));
    await tester.tap(find.text('Isi saldo'));
    await tester.pumpAndSettle();
    expect(find.text('+Rp. 50.000'), findsOneWidget);
    expect(find.text('-Rp. 33.000'), findsOneWidget);
    expect(find.text('ID kurir kiki'), findsOneWidget);
    expect(balances.asked.toSet(), {(driverId: 'kiki', partnerId: null)});
  });

  /// What the alarm asked of `MainActivity`.
  late List<String> native;
  var allowed = true;

  void listenToPhone(WidgetTester tester) {
    native = [];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('mapalus/order_alarm'),
      (call) async {
        if (call.method == 'isAllowed') return allowed;
        native.add(call.method);
        return null;
      },
    );
  }

  testWidgets('on duty the database hears where the kurir is, now and then', (
    tester,
  ) async {
    listenToPhone(tester);
    await start(tester, _courier, PartnerMode.kurir);
    orders
      ..mine.add([])
      ..pool.add([]);
    await drivers.setOnDuty(false);
    await tester.pumpAndSettle();
    expect(phone.followed, isFalse);
    await drivers.setOnDuty(true);
    await tester.pumpAndSettle();
    expect(phone.followed, isTrue);

    final start0 = DateTime(2026);
    DateTime after(int minutes) => start0.add(Duration(minutes: minutes));
    phone.at(1.4700, after(0));
    phone.at(1.4705, after(1)); // 55 m
    phone.at(1.4720, after(2)); // 220 m
    phone.at(1.4720, after(6));
    phone.at(1.4720, after(7)); // 5 minutes after the last one
    await tester.pumpAndSettle();
    expect(drivers.positions, [1.4700, 1.4720, 1.4720]);
    drivers.refuse = const AppException('offline');
    phone.at(1.4800, after(8));
    await tester.pumpAndSettle();
    drivers.refuse = null;
    phone.at(1.4800, after(9));
    await tester.pumpAndSettle();
    expect(drivers.positions.last, 1.4800);

    phone.places.addError(const LocationServiceDisabledException());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Aktifkan lokasi'));
    await tester.pumpAndSettle();
    expect(phone.asked, 1);
    expect(find.text('Aktifkan lokasi'), findsNothing);
    expect(phone.followed, isTrue);

    await drivers.setOnDuty(false);
    await tester.pumpAndSettle();
    expect(phone.followed, isFalse);
  });

  testWidgets('one of Mapalus own has no switch and is not followed', (
    tester,
  ) async {
    listenToPhone(tester);
    await start(tester, _courier, PartnerMode.kurir);
    orders
      ..mine.add([])
      ..pool.add([]);
    drivers.live.add(
      Driver(
        id: 'kiki',
        name: 'Kiki',
        status: DriverStatus.approved,
        createdAt: DateTime.now(),
        onDuty: true,
        isBackup: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Kurir Mapalus'), findsOneWidget);
    expect(find.byTooltip('Siap terima pesanan'), findsNothing);
    expect(phone.followed, isFalse);
  });

  group('an order for now', () {
    final now = PoolOrder(
      id: 'cepat',
      partnerName: 'Dapur Mia',
      partnerLocation: const Location(place: 'Jl. Sam Ratulangi 12'),
      distance: 2.4,
      deliveryFee: 9000,
      selectedTime: DeliveryTimeConfig.fallback().toDeliveryTimes().first,
      selectedDate: DateTime.now(),
      readyAt: DateTime(2026, 12, 31, 12, 15),
      joins: 123,
      due: true,
    );
    const later = PoolOrder(
      id: 'nanti',
      partnerName: 'Toko Nanti',
      deliveryFee: 5000,
    );

    Future<void> ring(WidgetTester tester, {bool there = true}) async {
      listenToPhone(tester);
      await Jiffy.setLocale('id');
      await start(tester, _courier, PartnerMode.kurir);
      await drivers.setOnDuty(true);
      orders
        ..mine.add([])
        ..pool.add([now, later])
        ..poolNow = [if (there) now];
      await tester.pumpAndSettle();
      openOrderAlarm(container.read(appRouterProvider), {
        'type': orderAlarmType,
        'order_id': 'cepat',
        'body': 'Dapur Mia · Ongkir Rp 9.000',
        'seconds': '30',
      });
      // Not pumpAndSettle, which would let the time run out.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump();
    }

    testWidgets('taken: the ring stops, and the phone is unlocked first', (
      tester,
    ) async {
      await ring(tester);
      final alarm = find.byType(OrderAlarmScreen);
      for (final text in [
        'Dapur Mia',
        'Satu jalan dengan #123',
        'Pesanan siap 12.15',
        'Diantar 2.4 km dari toko',
      ]) {
        expect(
          find.descendant(of: alarm, matching: find.text(text)),
          findsOneWidget,
        );
      }
      expect(native, ['shown']);
      await tester.tap(find.text('Ambil pesanan'));
      await tester.pumpAndSettle();
      expect(orders.calls, ['claim cepat']);
      expect(push.stops, 1);
      expect(native, ['shown', 'unlock']);
      expect(find.byTooltip('Siap terima pesanan'), findsOneWidget);
    });

    testWidgets('declined: still on the Dashboard, never in the queue', (
      tester,
    ) async {
      await ring(tester);
      await tester.tap(find.text('Tolak'));
      await tester.pumpAndSettle();
      expect(orders.calls, ['decline cepat']);
      expect(push.stops, greaterThan(0));
      expect(native, ['shown', 'leave']);
      expect(find.text('Butuh kurir sekarang'), findsOneWidget);
      expect(find.text('Dapur Mia'), findsOneWidget);
      expect(find.text('1'), findsOneWidget); // the badge counts only the other
      await tester.tap(find.text('Antrean'));
      await tester.pumpAndSettle();
      expect(find.text('Toko Nanti'), findsOneWidget);
      expect(find.text('Dapur Mia'), findsNothing);
    });

    testWidgets('unanswered: closes itself and is not declined', (
      tester,
    ) async {
      await ring(tester);
      await tester.pump(const Duration(seconds: 25));
      expect(find.text('Tolak'), findsOneWidget);
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();
      expect(find.text('Tolak'), findsNothing);
      expect(orders.calls, isEmpty);
      expect(native, ['shown', 'leave']);
      expect(find.text('Butuh kurir sekarang'), findsOneWidget);
    });

    testWidgets('taken by someone else: says so and closes', (tester) async {
      await ring(tester);
      orders.pool.add([later]);
      await tester.pump();
      await tester.pump();
      expect(find.text('Pesanan sudah tidak tersedia'), findsOneWidget);
      expect(find.text('Ambil pesanan'), findsNothing);
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(find.text('Pesanan sudah tidak tersedia'), findsNothing);
    });

    testWidgets('gone before it opened', (tester) async {
      await ring(tester, there: false);
      expect(find.text('Pesanan sudah tidak tersedia'), findsOneWidget);
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
    });

    testWidgets('a claim that fails says why, and can be tried again', (
      tester,
    ) async {
      await ring(tester);
      orders.refuse = const AppException('balance_too_low');
      await tester.tap(find.text('Ambil pesanan'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(SnackBar), findsOneWidget);
      orders.refuse = null;
      await tester.tap(find.text('Tolak'), warnIfMissed: false);
      await tester.pumpAndSettle();
    });

    group('arrives as a push', () {
      setUp(() => wholeApp = true);
      tearDown(() => wholeApp = false);

      Future<void> arrive(
        WidgetTester tester,
        UserApp who, [
        PartnerMode? mode,
      ]) async {
        listenToPhone(tester);
        await start(tester, who, mode);
        orders
          ..mine.add([])
          ..pool.add([now])
          ..poolNow = [now];
        push.open({'type': orderAlarmType, 'order_id': 'cepat'});
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump();
      }

      testWidgets('no service chosen yet: rings, and taking it chooses', (
        tester,
      ) async {
        await arrive(tester, _courier);
        expect(push.stops, 0);
        expect(find.text('Dapur Mia'), findsOneWidget);
        await tester.tap(find.text('Ambil pesanan'));
        await tester.pumpAndSettle();
        expect(orders.calls, ['claim cepat']);
        expect(native, ['shown', 'unlock']);
        expect(container.read(partnerModeProvider), PartnerMode.kurir);
        expect(find.text('Pilih layanan'), findsNothing);
      });

      testWidgets('no service chosen yet, and declined: still to choose', (
        tester,
      ) async {
        await arrive(tester, _courier);
        await tester.tap(find.text('Tolak'));
        await tester.pumpAndSettle();
        expect(orders.calls, ['decline cepat']);
        expect(find.text('Pilih layanan'), findsOneWidget);
      });

      testWidgets('working as a shop: stays quiet', (tester) async {
        await arrive(tester, _merchant, PartnerMode.foodGroceries);
        expect(push.stops, 1);
        expect(native, ['leave']);
        expect(find.byType(OrderAlarmScreen), findsNothing);
      });
    });

    testWidgets('tapping its banner does not open it twice', (tester) async {
      await ring(tester);
      openOrderAlarm(container.read(appRouterProvider), {
        'type': orderAlarmType,
        'order_id': 'cepat',
      });
      await tester.pump();
      expect(native, ['shown', 'shown']); // or the cover would stay
      await tester.tap(find.text('Tolak'));
      await tester.pumpAndSettle();
      expect(find.text('Tolak'), findsNothing);
    });
  });

  group('a new order at the shop', () {
    Future<void> ring(
      WidgetTester tester, [
      PartnerMode? mode = PartnerMode.foodGroceries,
    ]) async {
      listenToPhone(tester);
      await Jiffy.setLocale('id');
      await start(tester, _merchant, mode);
      orders
        ..queue.add([])
        ..detail = _order('baru', OrderStatus.placed).copyWith(
          note: 'Rumah cat hijau',
          delivery: _delivery(DateTime.now()),
          products: const [
            ProductOrder(
              product: Product(id: 'n', name: 'Nasi', price: 15000),
              quantity: 2,
              totalPrice: 30000,
            ),
          ],
        );
      await tester.pumpAndSettle();
      openOrderAlarm(container.read(appRouterProvider), {
        'type': shopAlarmType,
        'order_id': 'baru',
        'body': 'Rp 30.000 - 1 produk',
      });
      // Not pumpAndSettle, which would let the time run out.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump();
    }

    testWidgets('accepted: stays behind the lock, with the order open', (
      tester,
    ) async {
      await ring(tester);
      expect(find.text('Pendapatan toko'), findsOneWidget);
      expect(find.text('2× Nasi'), findsOneWidget);
      // Anyone can see this screen, so nothing of the customer.
      expect(find.textContaining('cat hijau'), findsNothing);
      expect(find.text('Ada catatan dari pelanggan'), findsOneWidget);
      expect(find.text(orders.detail!.orderBy.name), findsNothing);
      bool chosen(String label) =>
          tester.widget<MChip>(find.widgetWithText(MChip, label)).active;
      expect(chosen('10 mnt'), isTrue); // the shop's last answer
      await tester.tap(find.text('20 mnt'));
      await tester.pump();
      expect((chosen('10 mnt'), chosen('20 mnt')), (false, true));
      await tester.tap(find.text('Terima & panggil kurir'));
      await tester.pumpAndSettle();
      expect(orders.calls, ['accept baru 20']);
      expect(push.stops, 1);
      expect(native, ['shown', 'leave']);
      expect(find.byType(OrderAlarmScreen), findsNothing);
      expect(find.byType(OrderDetailScreen), findsOneWidget);
    });

    testWidgets('rejected with a reason, and with time to choose one', (
      tester,
    ) async {
      await ring(tester);
      await tester.tap(find.text('Tolak'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(push.stops, 1);
      await tester.pump(const Duration(seconds: 60));
      await tester.tap(find.text('Stok habis'));
      await tester.pump();
      await tester.tap(find.widgetWithText(MButton, 'Tolak pesanan'));
      await tester.pumpAndSettle();
      expect(orders.calls, ['reject baru Stok habis']);
      expect(native, ['shown', 'leave']);
      expect(find.byType(OrderAlarmScreen), findsNothing);
    });

    testWidgets('a reason sheet left open closes with the alarm', (
      tester,
    ) async {
      await ring(tester);
      await tester.tap(find.text('Tolak'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(minutes: 3));
      await tester.pumpAndSettle();
      expect(orders.calls, isEmpty);
      expect(find.text('Tolak pesanan'), findsNothing);
      expect(find.byType(OrderAlarmScreen), findsNothing);
      expect(native, ['shown', 'leave']);
      expect(find.text('Belum ada pesanan baru'), findsOneWidget);
    });

    testWidgets('rings too while no service is chosen', (tester) async {
      await ring(tester, null);
      expect(find.text('Pendapatan toko'), findsOneWidget);
      await tester.tap(find.text('Terima & panggil kurir'));
      await tester.pumpAndSettle();
      expect(orders.calls, ['accept baru']);
      expect(native, ['shown', 'leave']);
      expect(find.text('Makanan & Minuman'), findsOneWidget);
    });

    testWidgets('unanswered: closes itself and answers nothing', (
      tester,
    ) async {
      await ring(tester);
      await tester.pump(const Duration(seconds: 46));
      await tester.pumpAndSettle();
      expect(orders.calls, isEmpty);
      expect(find.byType(OrderAlarmScreen), findsNothing);
      expect(native, ['shown', 'leave']);
    });

    testWidgets('canceled by the customer: says so and closes', (tester) async {
      await ring(tester);
      orders.changes.add(orders.detail!.copyWith(status: OrderStatus.canceled));
      await tester.pump();
      await tester.pump();
      expect(find.text('Pesanan sudah tidak tersedia'), findsOneWidget);
      expect(find.text('Terima & panggil kurir'), findsNothing);
      expect(push.stops, 1);
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(find.byType(OrderAlarmScreen), findsNothing);
    });

    testWidgets('an answer that fails says why, and can be tried again', (
      tester,
    ) async {
      await ring(tester);
      orders.refuse = const AppException('order_not_available');
      await tester.tap(find.text('Terima & panggil kurir'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Status pesanan ini sudah berubah'), findsOneWidget);
      expect(find.byType(OrderAlarmScreen), findsOneWidget);
      await tester.pump(const Duration(seconds: 50));
      await tester.pumpAndSettle();
      expect(find.byType(OrderAlarmScreen), findsNothing);
    });

    testWidgets('the next order takes the place of one left ringing', (
      tester,
    ) async {
      await ring(tester);
      orders.detail = _order('kedua', OrderStatus.placed);
      openOrderAlarm(container.read(appRouterProvider), {
        'type': shopAlarmType,
        'order_id': 'kedua',
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump();
      await tester.tap(find.text('Terima & panggil kurir').last);
      await tester.pumpAndSettle();
      expect(orders.calls, ['accept kedua']);
      expect(find.byType(OrderAlarmScreen), findsNothing);
    });

    testWidgets('the dashboard asks for the permission only while missing', (
      tester,
    ) async {
      listenToPhone(tester);
      allowed = false;
      addTearDown(() => allowed = true);
      await start(tester, _merchant, PartnerMode.foodGroceries);
      orders.queue.add([]);
      await tester.pumpAndSettle();
      expect(find.text('Alarm pesanan belum aktif'), findsOneWidget);
      allowed = true;
      await tester.tap(find.text('Izinkan'));
      await tester.pumpAndSettle();
      expect(find.text('Alarm pesanan belum aktif'), findsNothing);
    });
  });

  testWidgets('duty is switched with a slide, on and off', (tester) async {
    await start(tester, _courier, PartnerMode.kurir);
    await drivers.setOnDuty(false);
    orders.mine.add([]);
    orders.pool.add([]);
    await tester.pumpAndSettle();
    final knob = find.byIcon(Icons.arrow_forward_rounded);

    await tester.tap(find.byTooltip('Tidak terima pesanan'));
    await tester.pumpAndSettle();
    await tester.tap(knob);
    await tester.drag(knob, const Offset(120, 0)); // not far enough
    await tester.pumpAndSettle();
    expect(find.text('Geser untuk aktifkan'), findsOneWidget);
    expect(find.byTooltip('Tidak terima pesanan'), findsOneWidget);

    drivers.refuse = const AppException('order_not_available');
    await tester.drag(knob, const Offset(600, 0));
    await tester.pumpAndSettle();
    expect(find.text('Status pesanan ini sudah berubah'), findsOneWidget);
    drivers.refuse = null;
    await tester.drag(knob, const Offset(600, 0)); // it went back
    await tester.pumpAndSettle();
    expect(find.byType(MSwipeToConfirm), findsNothing);

    await tester.tap(find.byTooltip('Siap terima pesanan'));
    await tester.pumpAndSettle();
    // As a screen reader does it.
    final slide = find.semantics.byLabel('Geser untuk nonaktifkan');
    tester.semantics.tap(slide);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Tidak terima pesanan'), findsOneWidget);
  });

  testWidgets('going on duty says when the phone cannot ring', (tester) async {
    await start(tester, _courier, PartnerMode.kurir);
    await drivers.setOnDuty(false);
    orders.mine.add([]);
    orders.pool.add([]);
    await tester.pumpAndSettle();
    push.allowed = false;
    await tester.tap(find.byTooltip('Tidak terima pesanan'));
    await tester.pumpAndSettle();
    await tester.drag(
      find.byIcon(Icons.arrow_forward_rounded),
      const Offset(600, 0),
    );
    await tester.pumpAndSettle();
    expect(find.byTooltip('Siap terima pesanan'), findsOneWidget);
    expect(find.textContaining('tidak akan berdering'), findsOneWidget);
  });

  testWidgets('a courier whose balance covers nothing tops up first', (
    tester,
  ) async {
    await Jiffy.setLocale('id');
    await start(tester, _courier, PartnerMode.kurir, [
      _entry(BalanceKind.correction, -12500),
    ]);
    drivers.live.add(
      Driver(
        id: 'kiki',
        name: 'Kiki',
        status: DriverStatus.approved,
        createdAt: DateTime.now(),
      ),
    );
    orders.mine.add([]);
    orders.pool.add([
      const PoolOrder(
        id: 'mahal',
        partnerName: 'Toko Mahal',
        deliveryFee: 5000,
        amount: 33000,
      ),
    ]);
    await tester.pumpAndSettle();
    expect(find.text('Lihat antrean'), findsNothing);
    expect(find.textContaining('Saldo kamu -Rp. 12.500'), findsOneWidget);
    await tester.tap(find.text('Isi saldo'));
    await tester.pumpAndSettle();
    expect(find.text('ID kurir kiki'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget); // the tab, not a page

    orders.pool.add([
      const PoolOrder(id: 'gratis', partnerName: 'Toko', deliveryFee: 5000),
    ]);
    await tester.tap(find.text('Dashboard'));
    await tester.pumpAndSettle();
    expect(find.text('Lihat antrean'), findsOneWidget);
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

  group('a kurir withdraws their balance', () {
    final topUp = BalanceEntry(
      id: 't',
      kind: BalanceKind.topUp,
      amount: 1250000,
      createdAt: DateTime.now(),
    );
    final driver = Driver(
      id: 'kiki',
      name: 'Kiki',
      status: DriverStatus.approved,
      createdAt: DateTime.now(),
    );

    testWidgets('asks once, waits, and reads in the app that it was paid', (
      tester,
    ) async {
      await start(tester, _courier, PartnerMode.kurir, [topUp]);
      drivers.live.add(driver);
      orders.mine.add([]);
      orders.pool.add([]);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Saldo'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tarik saldo'));
      await tester.pumpAndSettle();

      final sheet = find.byType(BottomSheet);
      final fields = find.descendant(
        of: sheet,
        matching: find.byType(TextField),
      );
      await tester.enterText(fields.at(0), '1250001');
      await tester.enterText(fields.at(1), 'BCA');
      await tester.enterText(fields.at(2), '1234567890');
      await tester.enterText(fields.at(3), 'Kiki Lumentut');
      await tester.pump();
      expect(find.text('Paling banyak Rp. 1.250.000'), findsOneWidget);
      // Nothing to send yet.
      await tester.tap(
        find.descendant(of: sheet, matching: find.text('Tarik saldo')).last,
      );
      expect(balances.requested, isEmpty);

      await tester.tap(find.text('Tarik semua'));
      await tester.pump();
      balances.refuse = const AppException('network');
      await tester.tap(find.text('Tarik Rp. 1.250.000'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Koneksi internet'), findsOneWidget);
      balances.refuse = null;
      await tester.tap(find.text('Tarik Rp. 1.250.000'));
      await tester.pumpAndSettle();
      expect(sheet, findsNothing);
      final [first, second] = balances.requested;
      expect(second, first); // the same id, so it is asked once
      expect(
        (first.$2, first.$3, first.$4, first.$5, first.$6),
        (1250000, 'BCA', '1234567890', 'Kiki Lumentut', null),
      );

      expect(find.text('Menunggu persetujuan'), findsOneWidget);
      expect(find.text('-Rp. 1.250.000'), findsOneWidget); // in the history
      await tester.tap(find.text('Tarik saldo')); // nothing is left
      await tester.pumpAndSettle();
      expect(sheet, findsNothing);
      balances.now(
        balances.withdrawal!.copyWith(status: WithdrawalStatus.approved),
      );
      await tester.pumpAndSettle();
      expect(find.text('Disetujui'), findsOneWidget);
      await tester.tap(find.text('Dashboard'));
      await tester.pumpAndSettle();
      expect(find.text('Disetujui'), findsNothing);

      // No push needed: the card comes with the live update.
      balances.now(
        balances.withdrawal!.copyWith(
          status: WithdrawalStatus.paid,
          reference: 'FT1',
          settledAt: DateTime.now(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Rp. 1.250.000 sudah ditransfer'), findsOneWidget);
      await tester.tap(find.text('Saldo'));
      await tester.pumpAndSettle();
      expect(find.text('Nomor referensi bank: FT1'), findsOneWidget);
      balances.entries.insert(0, topUp); // filled again, for the next time
      await tester.tap(find.text('Oke, mengerti'));
      await tester.pumpAndSettle();
      expect(find.text('Sudah ditransfer'), findsNothing);
      await tester.tap(find.text('Dashboard'));
      await tester.pumpAndSettle();
      expect(find.byType(MToast), findsNothing);

      // Next time only the amount is left to fill in.
      await tester.tap(find.text('Saldo'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tarik saldo'));
      await tester.pumpAndSettle();
      expect(fields, findsOneWidget);
      expect(find.text('BCA 1234567890'), findsOneWidget);
      await tester.tap(find.text('Ubah'));
      await tester.pumpAndSettle();
      expect(fields, findsNWidgets(4));
    });

    testWidgets('the first time to the account of the sign-up', (tester) async {
      await start(tester, _courier, PartnerMode.kurir, [topUp]);
      drivers.live.add(
        driver.copyWith(
          bank: 'BRI',
          accountNumber: '51230100',
          accountOwner: 'Kiki Rumondor',
        ),
      );
      orders.mine.add([]);
      orders.pool.add([]);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Saldo'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tarik saldo'));
      await tester.pumpAndSettle();
      expect(find.text('BRI 51230100'), findsOneWidget);
      await tester.tap(find.text('Tarik semua'));
      await tester.pump();
      await tester.tap(find.text('Tarik Rp. 1.250.000'));
      await tester.pumpAndSettle();
      final asked = balances.requested.single;
      expect(
        (asked.$3, asked.$4, asked.$5),
        ('BRI', '51230100', 'Kiki Rumondor'),
      );
    });

    testWidgets('the push opens the balance', (tester) async {
      wholeApp = true;
      addTearDown(() => wholeApp = false);
      await start(tester, _courier, PartnerMode.kurir, [topUp]);
      drivers.live.add(driver);
      orders.mine.add([]);
      orders.pool.add([]);
      balances.now(
        Withdrawal(
          id: 'w',
          driverId: 'kiki',
          amount: 50000,
          status: WithdrawalStatus.rejected,
          reason: 'Nomor salah',
          createdAt: DateTime.now(),
        ),
      );
      await tester.pumpAndSettle();
      push.open({'type': 'withdrawal', 'withdrawal_id': 'w'});
      await tester.pumpAndSettle();
      expect(find.text('Tarik saldo'), findsOneWidget);
      expect(find.text('Alasan: Nomor salah'), findsOneWidget);
    });

    testWidgets('a shop asks the same way, and its push opens its balance', (
      tester,
    ) async {
      wholeApp = true;
      addTearDown(() => wholeApp = false);
      await start(tester, _merchant, PartnerMode.foodGroceries, [topUp]);
      // Of the kurir's balance, which this mode does not show.
      push.open({'type': 'withdrawal', 'withdrawal_id': 'w'});
      await tester.pumpAndSettle();
      expect(find.text('Tarik saldo'), findsNothing);
      push.open({
        'type': 'withdrawal',
        'withdrawal_id': 'w',
        'partner_id': 'warung',
      });
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tarik saldo'));
      await tester.pumpAndSettle();
      final fields = find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byType(TextField),
      );
      for (final (i, text) in [
        '50000',
        'BRI',
        '1234567890',
        'Mia Rumengan',
      ].indexed) {
        await tester.enterText(fields.at(i), text);
      }
      await tester.pump();
      await tester.tap(find.text('Tarik Rp. 50.000'));
      await tester.pumpAndSettle();
      expect(balances.requested.single.$6, 'warung');
      expect(find.text('Menunggu persetujuan'), findsOneWidget);
      expect(find.text('Rp. 1.200.000'), findsOneWidget); // taken at once
      for (final status in [
        WithdrawalStatus.pending,
        WithdrawalStatus.approved,
      ]) {
        balances.now(balances.withdrawal!.copyWith(status: status));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Tarik saldo')); // one at a time
        await tester.pumpAndSettle();
        expect(find.byType(BottomSheet), findsNothing);
      }
    });

    testWidgets('a suspended one still gets to their money', (tester) async {
      await start(tester, _courier, PartnerMode.kurir, [topUp]);
      drivers.live.add(driver.copyWith(status: DriverStatus.suspended));
      await tester.pumpAndSettle();
      await tester.tap(find.text('SALDO'));
      await tester.pumpAndSettle();
      expect(find.text('Tarik saldo'), findsOneWidget);
    });
  });

  group('topping up', () {
    final driver = Driver(
      id: 'kiki',
      name: 'Kiki',
      status: DriverStatus.approved,
      createdAt: DateTime.now(),
    );
    Future<void> openBalance(WidgetTester tester) async {
      await start(tester, _courier, PartnerMode.kurir);
      drivers.live.add(driver);
      orders.mine.add([]);
      orders.pool.add([]);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Saldo'));
      await tester.pumpAndSettle();
    }

    final sheet = find.byType(BottomSheet);

    testWidgets('sends the proof once, waits, and reads how it ended', (
      tester,
    ) async {
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String;
          }
          return null;
        },
      );
      await openBalance(tester);
      await tester.tap(find.byTooltip('Salin ID kurir'));
      await tester.pumpAndSettle();
      expect(copied, 'kiki'); // without the label
      expect(find.byTooltip('Tersalin'), findsOneWidget);

      await tester.tap(find.text('Isi saldo'));
      await tester.pumpAndSettle();
      expect(find.text('Transfer ke BCA'), findsOneWidget);
      expect(find.text('a.n. Mapalus'), findsOneWidget);
      await tester.tap(find.byTooltip('Salin nomor rekening'));
      await tester.pump();
      expect(copied, '9988776655');

      final amount = find.descendant(
        of: sheet,
        matching: find.byType(TextField),
      );
      MButton button() => tester.widget<MButton>(
        find.descendant(of: sheet, matching: find.byType(MButton)).last,
      );
      await tester.enterText(amount, '100000');
      await tester.pump();
      expect(button().onPressed, isNull); // no proof yet
      tester
          .widget<PhotoField>(find.byType(PhotoField))
          .onPicked(File('assets/icons/icon-1024x1024.png'));
      await tester.pump();
      for (final wrong in ['49999', '1000001']) {
        await tester.enterText(amount, wrong);
        await tester.pump();
        expect(button().onPressed, isNull);
      }
      expect(find.text('Paling banyak Rp. 1.000.000'), findsOneWidget);
      await tester.enterText(amount, '100000');
      await tester.pumpAndSettle();

      final send = find.text('Kirim bukti Rp. 100.000');
      await tester.ensureVisible(send);
      balances.refuse = const AppException('network');
      await tester.tap(send);
      await tester.pumpAndSettle();
      expect(find.textContaining('Koneksi internet'), findsOneWidget);
      balances.refuse = null;
      await tester.ensureVisible(send);
      await tester.tap(send);
      await tester.pumpAndSettle();
      expect(sheet, findsNothing);
      final [first, second] = balances.sent;
      expect(second, first); // the same id, so it is asked once
      expect((first.$2, first.$3), (_ofKiki, 100000));

      expect(find.text('Isi saldo sedang dicek'), findsOneWidget);
      expect(find.text('Rp. 0'), findsOneWidget); // nothing is added yet
      await tester.tap(find.text('Isi saldo')); // one at a time
      await tester.pumpAndSettle();
      expect(sheet, findsNothing);

      await tester.tap(find.text('Dashboard'));
      await tester.pumpAndSettle();
      expect(find.byType(MToast), findsNothing);
      balances.nowTopUp(
        balances.topUp!.copyWith(
          status: TopUpStatus.rejected,
          reason: 'Uang belum masuk',
          settledAt: DateTime.now(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Isi saldo Rp. 100.000 ditolak'), findsOneWidget);
      await tester.tap(find.text('Saldo'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Alasan: Uang belum masuk'), findsOneWidget);
      await tester.tap(find.text('Oke, mengerti'));
      await tester.pumpAndSettle();
      expect(find.text('Isi saldo ditolak'), findsNothing);
      await tester.tap(find.text('Isi saldo')); // and again
      await tester.pumpAndSettle();
      expect(sheet, findsOneWidget);
    });

    testWidgets('fills it before balances are switched on', (tester) async {
      _App.use(_App._on.copyWith(active: false));
      await openBalance(tester);
      await tester.tap(find.text('Isi saldo'));
      await tester.pumpAndSettle();
      expect(find.text('9988776655'), findsOneWidget);
    });

    testWidgets('not without an account to transfer to', (tester) async {
      _App.use(const BalanceSettings(active: true));
      await openBalance(tester);
      await tester.tap(find.text('Isi saldo'));
      await tester.pumpAndSettle();
      expect(find.textContaining('belum diatur admin'), findsOneWidget);
      expect(find.byType(PhotoField), findsNothing);

      // Filled in since.
      _App.settings = _App._on;
      await tester.tap(find.text('Coba lagi'));
      await tester.pumpAndSettle();
      expect(find.text('9988776655'), findsOneWidget);
    });

    testWidgets('the push opens the balance', (tester) async {
      wholeApp = true;
      addTearDown(() => wholeApp = false);
      await start(tester, _courier, PartnerMode.kurir);
      drivers.live.add(driver);
      orders.mine.add([]);
      orders.pool.add([]);
      balances.nowTopUp(
        TopUp(
          id: 't',
          driverId: 'kiki',
          amount: 50000,
          status: TopUpStatus.confirmed,
          createdAt: DateTime.now(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Rp. 50.000 masuk ke saldo'), findsOneWidget);
      push.open({'type': 'top_up', 'top_up_id': 't'});
      await tester.pumpAndSettle();
      expect(find.text('Isi saldo berhasil'), findsOneWidget);
    });

    testWidgets('a shop does the same, and its push opens its balance', (
      tester,
    ) async {
      wholeApp = true;
      addTearDown(() => wholeApp = false);
      await start(tester, _merchant, PartnerMode.foodGroceries);
      push.open({'type': 'top_up', 'top_up_id': 't', 'partner_id': 'warung'});
      await tester.pumpAndSettle();
      await tester.tap(find.text('Isi saldo'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.descendant(of: sheet, matching: find.byType(TextField)),
        '60000',
      );
      tester
          .widget<PhotoField>(find.byType(PhotoField))
          .onPicked(File('assets/icons/icon-1024x1024.png'));
      await tester.pumpAndSettle();
      final send = find.text('Kirim bukti Rp. 60.000');
      await tester.ensureVisible(send);
      await tester.tap(send);
      await tester.pumpAndSettle();
      expect(
        (balances.sent.single.$2, balances.sent.single.$3),
        (_ofWarung, 60000),
      );
      expect(find.text('Isi saldo sedang dicek'), findsOneWidget);
      await tester.tap(find.text('Isi saldo')); // one at a time
      await tester.pumpAndSettle();
      expect(sheet, findsNothing);
      balances.nowTopUp(
        balances.topUp!.copyWith(
          status: TopUpStatus.confirmed,
          settledAt: DateTime.now(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Isi saldo berhasil'), findsOneWidget);
    });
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
    await openOrder(
      tester,
      _order(
        'a',
        OrderStatus.placed,
      ).copyWith(delivery: _delivery(DateTime.now(), 1)),
    );
    await tester.tap(find.text('Terima Pesanan'));
    await tester.pumpAndSettle();
    expect(find.text('Antar sendiri'), findsNothing);
    expect(find.text('Siap diambil dalam'), findsNothing); // the slot says it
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

  testWidgets('the shop is changed from its card in the settings', (
    tester,
  ) async {
    await start(tester, _merchant, PartnerMode.foodGroceries);
    orders.queue.add(const []);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Pengaturan'));
    await tester.pumpAndSettle();
    expect(find.text('Ganti layanan'), findsOneWidget);

    Future<void> rename(String name) async {
      await tester.tap(find.text('Toko Warung'));
      await tester.pumpAndSettle();
      expect(find.text('Nama toko tidak boleh kosong'), findsNothing);
      await tester.enterText(find.byType(TextField).first, name);
      await tester.tap(find.text('Simpan perubahan'));
      await tester.pumpAndSettle();
    }

    await rename(' ');
    expect(find.text('Nama toko tidak boleh kosong'), findsOneWidget);
    expect(shops.edited, isNull);
    container.read(appRouterProvider).pop();
    await tester.pumpAndSettle();

    // The message of last time is gone, and the point on the map stays.
    await rename('Warung Mia');
    expect(shops.edited?.name, 'Warung Mia');
    expect(shops.edited?.location?.latitude, 1.31);
    expect(find.text('Ganti layanan'), findsOneWidget);
  });

  testWidgets('delete account: asks first, says why not, then signs out', (
    tester,
  ) async {
    Future<void> tapDelete() async {
      await tester.ensureVisible(find.text('Hapus akun'));
      await tester.tap(find.text('Hapus akun'));
      await tester.pumpAndSettle();
    }

    Future<void> openSheet() async {
      await tester.tap(find.byType(SettingsGearButton));
      await tester.pumpAndSettle();
      await tapDelete();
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
    await tapDelete();
    await confirm();
    expect(find.textContaining('Masih ada pesanan'), findsOneWidget);
    expect(find.text('Hapus akun'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 5));

    users.refuse = const AppException('login_again');
    await tapDelete();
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
    orders.pool.add([]);
    orders.mine.add([order]);
    await tester.pumpAndSettle();
    expect(find.text('Ambil di Toko Warung'), findsOneWidget);
    expect(find.text('Jl. Piere Tendean 5'), findsOneWidget);
    expect(find.text('1.3020, 124.9031'), findsOneWidget);
    expect(find.text('Pagar biru'), findsOneWidget);
    expect(find.text('Tagih, tunai atau transfer'), findsOneWidget);
    expect(find.text('Rp. 36.500'), findsOneWidget);

    String? opened;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/url_launcher'),
      (call) async {
        opened = (call.arguments as Map)['url'] as String?;
        return true;
      },
    );
    const map = 'https://www.google.com/maps/search/?api=1&query=';
    final stops = find.byTooltip('Buka di peta');
    await tester.tap(stops.first);
    expect(opened, '${map}1.31%2C124.91');
    await tester.tap(stops.last);
    expect(opened, '${map}1.302%2C124.9031');

    orders.detail = order;
    await tester.tap(find.text('Detail'));
    await tester.pumpAndSettle();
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

  testWidgets('a courier finishes the trip at hand first, and finds it back', (
    tester,
  ) async {
    await Jiffy.setLocale('id');
    final now = DateTime.now();
    await start(tester, _courier, PartnerMode.kurir);
    drivers.live.add(
      Driver(
        id: 'kiki',
        name: 'Kiki',
        status: DriverStatus.approved,
        createdAt: now,
      ),
    );
    orders.pool.add([]);
    final done = _order(
      'c',
      OrderStatus.finished,
    ).copyWith(deliveredAt: now, partnerName: 'Toko Lama', deliveryFee: 6000);
    orders.trips = [
      done,
      _order('d', OrderStatus.canceled).copyWith(
        lastUpdate: now,
        partnerName: 'Toko Batal',
        cancelReason: 'Salah alamat',
      ),
    ];
    orders.mine.add([
      _order('a', OrderStatus.claimed).copyWith(partnerName: 'Toko Baru'),
      _order('b', OrderStatus.inTransit).copyWith(number: 7),
      done,
    ]);
    await tester.pumpAndSettle();
    final deliver = find.text('Tandai Diantar');
    expect(
      tester.getTopLeft(deliver).dy,
      lessThan(tester.getTopLeft(find.text('Setelah itu')).dy),
    );
    await tester.tap(deliver);
    await tester.pumpAndSettle();
    expect(orders.calls, ['deliver b']);

    await tester.tap(find.text('Riwayat'));
    await tester.pumpAndSettle();
    // The total, the day and the trip; the canceled one earns nothing.
    expect(find.text('Rp. 6.000'), findsNWidgets(3));
    expect(find.text('1 pengantaran sampai'), findsOneWidget);
    expect(find.text('Toko Batal'), findsOneWidget);
    expect(find.text('Dibatalkan'), findsOneWidget);
    expect(find.textContaining('Salah alamat'), findsOneWidget);
    expect(find.text('Toko Baru'), findsNothing);
  });

  testWidgets('Riwayat loads in parts, with sums of all of it', (tester) async {
    await Jiffy.setLocale('id');
    // Noon, so that it is one day everywhere.
    final day = DateTime(2026, 1, 5, 12);
    await start(tester, _courier, PartnerMode.kurir);
    drivers.live.add(
      Driver(
        id: 'kiki',
        name: 'Kiki',
        status: DriverStatus.approved,
        createdAt: day,
      ),
    );
    orders.trips = [
      for (var i = 0; i < 120; i++)
        _order('$i', OrderStatus.finished).copyWith(
          deliveredAt: day.subtract(Duration(minutes: i)),
          partnerName: 'Toko $i',
          deliveryFee: 1000,
        ),
    ];
    orders.pool.add([]);
    orders.mine.add([]);
    await tester.pumpAndSettle();
    expect(orders.historyReads, 0); // not before the tab is open
    await tester.tap(find.text('Riwayat'));
    await tester.pumpAndSettle();
    expect(orders.historyReads, 1);
    // The total and the day, which has 51 of its 120 trips here.
    expect(find.text('Rp. 120.000'), findsNWidgets(2));
    expect(find.text('120 pengantaran sampai'), findsOneWidget);
    expect(find.text('Toko 119'), findsNothing);

    final list = find.descendant(
      of: find.byType(HistoryTab),
      matching: find.byType(Scrollable),
    );
    await tester.scrollUntilVisible(
      find.text('Toko 119'),
      600,
      scrollable: list,
    );
    await tester.pumpAndSettle();
    expect(orders.historyReads, 3);
    expect(find.byType(MLoadMore), findsNothing);

    // A change to the courier's orders reads it again, and it keeps its place.
    orders.trips = [_order('x', OrderStatus.canceled), ...orders.trips];
    orders.mine.add([]);
    await tester.pumpAndSettle();
    expect(orders.historyReads, 4);
    expect(find.text('Toko 118'), findsOneWidget);
  });

  testWidgets('Saldo shows older lines when scrolled to them', (tester) async {
    await Jiffy.setLocale('id');
    await start(tester, _merchant, PartnerMode.foodGroceries, [
      for (var i = 1; i <= 120; i++)
        _entry(BalanceKind.correction, 1, note: 'Baris $i'),
    ]);
    unawaited(container.read(appRouterProvider).push('/balance'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.textContaining('Baris 120'),
      600,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    expect(find.byType(MLoadMore), findsNothing);
  });

  testWidgets('switching service waits for open orders, and asks for no more', (
    tester,
  ) async {
    await start(tester, _merchant, PartnerMode.foodGroceries);
    orders.queue.add(const []);
    orders.mine.add([]);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Pengaturan'));
    await tester.pumpAndSettle();
    orders.past = [_order('a', OrderStatus.placed)];
    await tester.tap(find.text('Ganti layanan'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Selesaikan dulu pesanan'), findsOneWidget);
    expect(orders.asked!.statuses, {OrderStatus.placed, OrderStatus.accepted});
    expect(orders.asked!.limit, 1);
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

  testWidgets('each day shows its next date, from today', (tester) async {
    await Jiffy.setLocale('id');
    await start(tester, _merchant, PartnerMode.foodGroceries);
    orders.queue.add(const []);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Jam operasional'));
    await tester.pumpAndSettle();
    final today = manadoTime(DateTime.now());
    double? above;
    for (var i = 0; i < 7; i++) {
      final day = today.add(Duration(days: i));
      final date = DateFormat('d MMM', 'id').format(day);
      final name = tester.getTopLeft(find.text(weekdayNames[day.weekday - 1]));
      final note = find.text(i == 0 ? '$date · hari ini' : date);
      expect(tester.getTopLeft(note).dy, closeTo(name.dy, 10));
      expect(name.dy, greaterThan(above ?? 0));
      above = name.dy;
    }
  });

  testWidgets('a slide closes the shop, and the dashboard says so', (
    tester,
  ) async {
    await start(tester, _merchant, PartnerMode.foodGroceries);
    orders.queue.add(const []);
    await tester.pumpAndSettle();
    final clock = find.byTooltip('Jam operasional');
    Finder onClock(Finder part) => find.descendant(of: clock, matching: part);
    expect(onClock(find.text('Buka')), findsOneWidget);
    expect(onClock(find.byIcon(Icons.schedule_rounded)), findsOneWidget);
    await tester.tap(clock);
    await tester.pumpAndSettle();
    expect(find.text('Geser untuk tutup toko'), findsOneWidget);
    final knob = find.byIcon(Icons.arrow_forward_rounded);

    await tester.tap(knob);
    await tester.drag(knob, const Offset(120, 0)); // not far enough
    await tester.pumpAndSettle();
    expect(shops.byHand, isNull);

    shops.refuse = const AppException('order_not_available');
    await tester.drag(knob, const Offset(600, 0));
    await tester.pumpAndSettle();
    expect(find.text('Status pesanan ini sudah berubah'), findsOneWidget);
    shops.refuse = null;
    await tester.drag(knob, const Offset(600, 0)); // it went back
    await tester.pumpAndSettle();
    expect(shops.byHand, isFalse);
    expect(find.text('Geser untuk buka toko'), findsOneWidget);

    container.read(appRouterProvider).pop();
    await tester.pumpAndSettle();
    expect(onClock(find.text('Tutup')), findsOneWidget);
    expect(onClock(find.byIcon(Icons.lock_clock_outlined)), findsOneWidget);
  });

  testWidgets('a time picked just before "Simpan" is saved', (tester) async {
    await start(tester, _merchant, PartnerMode.foodGroceries);
    orders.queue.add(const []);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Jam operasional'));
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
