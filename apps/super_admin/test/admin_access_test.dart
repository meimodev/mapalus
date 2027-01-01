import 'dart:convert';
import 'dart:async';
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_flutter_commons/testing.dart';
import 'package:super_admin/app/auth/sign_in_screen.dart';
import 'package:super_admin/app/modules/balances_screen.dart';
import 'package:super_admin/app/modules/dashboard_screen.dart';
import 'package:super_admin/app/modules/driver_approval_screen.dart'
    show pendingDriversProvider;
import 'package:super_admin/app/modules/orders_screen.dart';
import 'package:super_admin/main.dart';
import 'package:super_admin/shared/admin_theme.dart';
import 'package:super_admin/shared/admin_widgets.dart';

final _now = DateTime(2026, 1, 1, 9);
const _account = AuthAccount(uid: 'ops', email: 'ops@example.com');

class _Session extends CurrentSession {
  @override
  Session build() => const Session(SessionStatus.loading);
  void set(Session session) => state = session;
}

class _Users extends Fake implements UserRepo {
  Object answer = true;

  /// The numbers that sign in to Warung Satu, each with its account.
  final shopLogins = {'owner': '+6281200000001'};
  @override
  Future<List<UserApp>> readShopLogins(String partnerId) async => [
    if (partnerId == 'a')
      for (final MapEntry(:key, :value) in shopLogins.entries)
        UserApp(id: key, name: 'Ibu Ani', phone: value),
  ];
  @override
  Future<void> changeLoginPhone(String userId, String phone) async =>
      shopLogins[userId] = phone;
  @override
  Future<void> reload() async {} // the session comes back the same
  @override
  Future<bool> isAdmin() async =>
      answer is bool ? answer as bool : throw answer;
}

class _Auth extends Fake implements AuthRepo {
  var google = 0;
  @override
  Future<void> signInWithGoogle() async => google++;
}

class _Storage extends Fake implements LocalStorageService {
  var mode = ThemeMode.dark;
  @override
  ThemeMode readThemeMode() => mode;
  @override
  Future<void> saveThemeMode(ThemeMode value) async => mode = value;
}

class _Partners extends Fake implements PartnerRepo {
  final created = <(Partner, String?, String?)>[];
  var opened = 0;
  List<Partner> shops = const [];
  @override
  Stream<List<Partner>> watchPartners() {
    opened++;
    return Stream.value(shops);
  }

  @override
  Stream<List<Partner>> watchPartnersByName({
    String search = '',
    required int limit,
  }) => Stream.value(shops);
  @override
  Stream<Partner?> watchPartner(String partnerId) =>
      Stream.value(shops.where((p) => p.id == partnerId).firstOrNull);

  Object? refuse;
  @override
  Future<Partner> createPartner(
    Partner partner, {
    String? merchantPhone,
    String? merchantEmail,
  }) async {
    if (refuse case final error?) throw error;
    created.add((partner, merchantPhone, merchantEmail));
    return partner.copyWith(id: 'new');
  }
}

class _App extends Fake implements AppRepo {
  var settings = const BalanceSettings(serviceFee: 3000, commissionRate: 0.15);
  @override
  Future<BalanceSettings> getBalanceSettings() async => settings;
  @override
  Future<void> setBalanceSettings(BalanceSettings value) async =>
      settings = value;
}

/// A picture of one dot.
final _pixel = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
);

class _Balances extends Fake implements BalanceRepo {
  final _live = StreamController<void>.broadcast();
  var withdrawals = [
    for (final (id, name, owner, at) in [
      ('w2', 'Kiki', 'Kiki', 2),
      ('w1', 'Stevanus', 'Maria', 1),
    ])
      Withdrawal(
        id: id,
        driverId: name,
        name: name,
        phone: '+6281200000002',
        amount: at == 1 ? 15000 : 125000,
        bank: 'BCA',
        accountNumber: '123456789$at',
        accountOwner: owner,
        status: WithdrawalStatus.pending,
        createdAt: _now.add(Duration(hours: at)),
      ),
  ];
  @override
  Stream<List<Withdrawal>> watchWithdrawals({
    BalanceOwner? owner,
    List<WithdrawalStatus> statuses = WithdrawalStatus.values,
    int limit = 0,
  }) async* {
    List<Withdrawal> rows() => [
      for (final w in withdrawals)
        if (statuses.contains(w.status)) w,
    ];
    yield rows();
    yield* _live.stream.map((_) => rows());
  }

  var topUps = [
    for (final (id, name, at) in [
      ('t2', 'Warung Satu', 2),
      ('t1', 'Stevanus', 1),
    ])
      TopUp(
        id: id,
        driverId: at == 1 ? 'id-$name' : null,
        partnerId: at == 1 ? null : 'warung',
        name: name,
        phone: '+6281200000002',
        amount: at * 100000,
        status: TopUpStatus.pending,
        createdAt: _now.add(Duration(hours: at)),
      ),
  ];
  @override
  Stream<List<TopUp>> watchTopUps({
    BalanceOwner? owner,
    List<TopUpStatus> statuses = TopUpStatus.values,
    int limit = 0,
  }) async* {
    List<TopUp> rows() => [
      for (final t in topUps)
        if (statuses.contains(t.status)) t,
    ];
    yield rows();
    yield* _live.stream.map((_) => rows());
  }

  /// Only Stevanus's is there.
  @override
  Future<Uint8List?> topUpProof(BalanceOwner owner) async =>
      owner == (driverId: 'id-Stevanus', partnerId: null) ? _pixel : null;

  void _settleTopUp(TopUp topUp, TopUpStatus status, [String reason = '']) {
    topUps = [
      for (final t in topUps)
        t.id == topUp.id
            ? t.copyWith(status: status, reason: reason, settledAt: _now)
            : t,
    ];
    _live.add(null);
  }

  final references = <String>[];
  @override
  Future<void> confirmTopUp(TopUp topUp, {required String reference}) async {
    if (reference.isEmpty) throw const AppException('reference_required');
    references.add(reference);
    _settleTopUp(topUp, TopUpStatus.confirmed);
  }

  @override
  Future<void> rejectTopUp(TopUp topUp, {required String reason}) async =>
      _settleTopUp(topUp, TopUpStatus.rejected, reason);

  void _change(String id, Withdrawal Function(Withdrawal) change) {
    withdrawals = [for (final w in withdrawals) w.id == id ? change(w) : w];
    _live.add(null);
  }

  void _settle(String id, Withdrawal Function(Withdrawal) change) =>
      _change(id, (w) => change(w).copyWith(settledAt: _now));

  @override
  Future<void> approveWithdrawal(String id) async =>
      _change(id, (w) => w.copyWith(status: WithdrawalStatus.approved));

  @override
  Future<void> completeWithdrawal(
    String id, {
    required String reference,
  }) async {
    if (reference.isEmpty) throw const AppException('reference_required');
    _settle(
      id,
      (w) => w.copyWith(status: WithdrawalStatus.paid, reference: reference),
    );
  }

  @override
  Future<void> rejectWithdrawal(String id, {required String reason}) async =>
      _settle(
        id,
        (w) => w.copyWith(status: WithdrawalStatus.rejected, reason: reason),
      );

  final recorded = <(String, BalanceOwner, BalanceKind, double, String)>[];
  Object? refuse;
  @override
  Stream<({double owed, List<BalanceAccount> accounts})> watchAccounts({
    required bool shops,
    String search = '',
    required int limit,
  }) => Stream.value((
    owed: 42500,
    accounts: [
      for (final (id, name, amount) in [
        if (shops) ...[
          ('a', 'Warung Satu', 25500.0),
          ('b', 'Warung Dua', -5000.0),
        ] else
          ('kiki', 'Kiki', 17000.0),
      ])
        (
          owner: (driverId: shops ? null : id, partnerId: shops ? id : null),
          name: name,
          phone: '',
          amount: amount,
        ),
    ],
  ));
  @override
  Stream<BalanceView> watch(BalanceOwner owner, {int limit = 100}) =>
      Stream.value((
        amount: owner.driverId == 'Kiki' ? -12500 : 18000,
        entries: const [],
      ));
  @override
  Future<BalanceEntry> record(
    String id, {
    required BalanceOwner owner,
    required BalanceKind kind,
    required double amount,
    String reference = '',
    String note = '',
  }) async {
    recorded.add((id, owner, kind, amount, reference));
    if (refuse case final error?) throw error;
    return BalanceEntry(
      id: id,
      kind: kind,
      amount: amount,
      createdAt: DateTime.now(),
    );
  }
}

/// Has the read and the one step an admin may take: any other would throw.
class _Orders extends Fake implements OrderRepo {
  final closed = <(String, String)>[];
  @override
  Future<OrderApp> closeUnpaid(String id, String reason) async {
    closed.add((id, reason));
    return _order(id, 'Warung Tiga', OrderStatus.canceled);
  }

  @override
  Stream<OrderApp> readOrderDetailStream(String orderId) => readOrdersStream(
    const GetOrdersRequest(),
  ).map((orders) => orders.firstWhere((o) => o.id == orderId));

  @override
  Stream<List<OrderApp>> readOrdersStream(GetOrdersRequest req) => Stream.value(
    [
          _order('a', 'Warung Satu', OrderStatus.placed),
          _order(
            'b',
            'Warung Dua',
            OrderStatus.claimed,
          ).copyWith(driverName: 'Kiki', driverPhone: '+6281200000002'),
          _order('c', 'Warung Tiga', OrderStatus.delivered).copyWith(
            driverId: 'kiki',
            driverName: 'Kiki',
            deliveryFee: 1000,
            courierCut: 33000,
          ),
        ]
        .where((o) => req.statuses.isEmpty || req.statuses.contains(o.status))
        .toList(),
  );
}

OrderApp _order(String id, String shop, OrderStatus status) => OrderApp(
  id: id,
  number: 656231 + id.codeUnitAt(0),
  products: const [],
  partnerId: id,
  partnerName: shop,
  status: status,
  lastUpdate: _now,
  createdAt: _now,
  orderBy: const UserApp(id: 'budi', name: 'Budi', phone: '+6281200000009'),
  payment: Payment(
    id: 'p',
    orderId: id,
    lastUpdate: _now,
    createdAt: _now,
    method: PaymentMethod.cash,
    amount: 25000,
    status: PaymentStatus.placed,
  ),
);

/// Before any test: a font that starts loading on a test's clock never arrives.
Future<void> _loadFonts() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;
  adminDarkTheme;
  final text = AdminText(AppColors.dark);
  [text.display, text.body, text.bodyStrong];
  await GoogleFonts.pendingFonts();
}

void main() {
  setUpAll(allowSmallGoldenDifference);
  setUpAll(_loadFonts);

  late _Session session;
  late _Users users;
  late _Auth auth;
  late _Partners partners;
  late _Balances balances;
  late _App app;
  late _Orders orders;
  late _Storage storage;
  late List<OrderApp> recent;

  Future<void> start(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    session = _Session();
    users = _Users();
    auth = _Auth();
    partners = _Partners();
    balances = _Balances();
    app = _App();
    orders = _Orders();
    storage = _Storage();
    recent = const [];
    await tester.pumpWidget(
      ProviderScope(
        retry: retryNetwork,
        overrides: [
          currentSessionProvider.overrideWith(() => session),
          userRepoProvider.overrideWithValue(users),
          authRepoProvider.overrideWithValue(auth),
          partnerRepoProvider.overrideWithValue(partners),
          orderRepoProvider.overrideWithValue(orders),
          localStorageServiceProvider.overrideWithValue(storage),
          balanceRepoProvider.overrideWithValue(balances),
          appRepoProvider.overrideWithValue(app),
          pendingDriversProvider.overrideWith(
            (ref) => Stream.error(const AppException('unknown')),
          ),
          recentOrdersProvider.overrideWith((ref) => Stream.value(recent)),
        ],
        child: const AdminApp(),
      ),
    );
    await tester.pump();
  }

  Future<void> signedIn(WidgetTester tester, Object answer) async {
    users.answer = answer;
    // An admin has no profile, so the shared login says "register".
    session.set(const Session(SessionStatus.register, account: _account));
    await tester.pumpAndSettle();
  }

  testWidgets('an admin gets in and stays in while the login renews', (
    tester,
  ) async {
    await start(tester);
    expect(find.byType(AdminSignInScreen), findsOneWidget);
    await signedIn(tester, true);
    expect(find.byType(DashboardScreen), findsOneWidget);
    // "Kurir menunggu" failed to load, so it must not read as zero.
    expect(find.text('—'), findsOneWidget);

    session.set(const Session(SessionStatus.loading, account: _account));
    await tester.pump();
    expect(find.byType(DashboardScreen), findsOneWidget);

    expect(partners.opened, 1);
    session.set(const Session(SessionStatus.guest));
    await tester.pumpAndSettle();
    expect(find.byType(AdminSignInScreen), findsOneWidget);

    // Signing out ended the live lists, so the next sign-in opens new ones.
    await signedIn(tester, true);
    expect(partners.opened, 2);
  });

  testWidgets('an order stuck for days fits its badge', (tester) async {
    await start(tester);
    recent = [
      _order(
        'a',
        'Warung Satu',
        OrderStatus.placed,
      ).copyWith(createdAt: DateTime.now().subtract(const Duration(days: 9))),
    ];
    await signedIn(tester, true); // a badge that is too narrow throws
    expect(find.text('12960 mnt'), findsOneWidget);
  });

  testWidgets('Google is the only way in', (tester) async {
    await start(tester);
    session.set(const Session(SessionStatus.guest));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);
    await tester.tap(find.byType(AdminButton)); // the only button
    await tester.pumpAndSettle();
    expect(auth.google, 1);
  });

  testWidgets('the menu opens over the page, and switches at once', (
    tester,
  ) async {
    await start(tester);
    await signedIn(tester, true);
    final page = tester.getRect(find.byType(DashboardScreen));
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: const Offset(700, 500));
    await mouse.moveTo(
      tester.getCenter(find.byIcon(Icons.receipt_long_outlined).last),
    );
    await tester.pumpAndSettle();
    expect(find.text('Verifikasi kurir'), findsOneWidget);
    expect(tester.getRect(find.byType(DashboardScreen)), page);

    await tester.tap(find.text('Order'));
    await tester.pump();
    await tester.pump(); // no time passes, so nothing can still be moving
    expect(find.byType(DashboardScreen), findsNothing);
    expect(tester.getRect(find.byType(OrdersScreen)), page);
  });

  testWidgets('anyone else is turned away', (tester) async {
    await start(tester);
    await signedIn(tester, false);
    expect(find.byType(DashboardScreen), findsNothing);
    expect(find.text('Akun ini bukan admin'), findsOneWidget);
  });

  testWidgets('a failed check is not a "no"', (tester) async {
    await start(tester);
    await signedIn(tester, const AppException('unknown'));
    expect(find.byType(DashboardScreen), findsNothing);
    expect(find.text('Akun ini bukan admin'), findsNothing);

    users.answer = true;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.byType(DashboardScreen), findsOneWidget);
  });

  testWidgets('a new shop needs a phone or an email', (tester) async {
    await start(tester);
    await signedIn(tester, true);
    await tester.tap(find.byIcon(Icons.storefront_outlined).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tambah mitra'));
    await tester.pumpAndSettle();
    final fields = find.descendant(
      of: find.byType(SingleChildScrollView),
      matching: find.byType(TextField),
    );
    await tester.enterText(fields.at(0), 'Warung');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(partners.created, isEmpty);

    await tester.enterText(fields.at(1), '0812 0000 0000');
    partners.refuse = const AppException('contact_already_linked');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(find.textContaining('sudah dipakai mitra lain'), findsOneWidget);
    partners.refuse = null;
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    final (shop, phone, email) = partners.created.single;
    expect((shop.name, phone, email), ('Warung', '+6281200000000', null));
  });

  testWidgets('a shop that lost its number gets a new login', (tester) async {
    await start(tester);
    partners.shops = const [
      Partner(id: 'a', name: 'Warung Satu'),
      Partner(id: 'b', name: 'Warung Dua'),
    ];
    await signedIn(tester, true);
    await tester.tap(find.byIcon(Icons.storefront_outlined).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Warung Dua'));
    await tester.pumpAndSettle();
    expect(find.text('Belum ada yang masuk ke toko ini.'), findsOneWidget);

    await tester.tap(find.text('Warung Satu'));
    await tester.pumpAndSettle();
    expect(find.text('+6281200000001'), findsOneWidget);
    await tester.tap(find.text('Ganti nomor'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(AdminTextField, 'Nomor baru'),
      '0812 0000 0002',
    );
    await tester.tap(find.text('Ganti nomor login'));
    await tester.pumpAndSettle();
    expect(users.shopLogins, {'owner': '+6281200000002'});
    expect(find.text('+6281200000002'), findsOneWidget);
  });

  testWidgets('a top-up is recorded once, also when the answer is lost', (
    tester,
  ) async {
    await start(tester);
    await signedIn(tester, true);
    await tester.tap(find.byIcon(Icons.account_balance_wallet_outlined).last);
    await tester.pumpAndSettle();
    expect(find.textContaining('Rp. 42.500'), findsOneWidget);

    // Nobody is chosen for the admin, because the list reorders as money moves.
    expect(find.text('Pilih kurir'), findsOneWidget);
    expect(find.text('ID kiki'), findsOneWidget);
    expect(find.text('Cari nama, telepon, atau ID'), findsOneWidget);
    await tester.tap(find.text('Kiki'));
    await tester.pumpAndSettle();
    expect(find.text('ID kurir'), findsOneWidget);
    // The account's own live amount, not the one from when it was chosen.
    expect(find.text('Rp. 18.000'), findsOneWidget);
    await tester.tap(find.text('Catat isi saldo'));
    await tester.pumpAndSettle();
    final fields = find.descendant(
      of: find.byType(Dialog),
      matching: find.byType(TextField),
    );
    await tester.enterText(fields.at(0), '50.000,5');
    await tester.enterText(fields.at(1), 'TRX1');
    await tester.pump();
    expect(find.text('Isi jumlah'), findsOneWidget);
    await tester.enterText(fields.at(0), '50.000');
    await tester.pump();
    balances.refuse = const AppException('network');
    await tester.tap(find.text('Catat Rp. 50.000'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Koneksi internet'), findsOneWidget);
    balances.refuse = null;
    await tester.tap(find.text('Catat Rp. 50.000'));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing);
    final [first, second] = balances.recorded;
    expect(second, first);
    expect(first.$2, (driverId: 'kiki', partnerId: null));
    expect((first.$3, first.$4, first.$5), (BalanceKind.topUp, 50000, 'TRX1'));

    // A correction can take off.
    await tester.tap(find.text('Toko'));
    await tester.pumpAndSettle();
    expect(find.text('Koreksi'), findsNothing);
    await tester.tap(find.text('Warung Satu'));
    await tester.pumpAndSettle();
    expect(find.text('ID kurir'), findsNothing);
    expect(find.text('Catat isi saldo'), findsOneWidget);
    await tester.tap(find.text('Koreksi'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kurangi'));
    await tester.enterText(fields.at(0), '4500');
    await tester.pump();
    await tester.tap(find.text('Catat -Rp. 4.500'));
    await tester.pumpAndSettle();
    expect(balances.recorded.last.$2, (driverId: null, partnerId: 'a'));
    expect(balances.recorded.last.$4, -4500);
  });

  testWidgets('withdrawals: the oldest first, approved and paid, or rejected', (
    tester,
  ) async {
    await start(tester);
    await signedIn(tester, true);
    // From the dashboard, and from the side rail, which counts what waits.
    await tester.ensureVisible(find.text('Tinjau (2)').last);
    await tester.tap(find.text('Tinjau (2)').last);
    await tester.pumpAndSettle();
    expect(find.text('Selesai'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.dashboard_outlined));
    await tester.pumpAndSettle();
    final inRail = find.widgetWithIcon(Badge, Icons.payments_outlined);
    expect(find.descendant(of: inRail, matching: find.text('2')), findsOne);
    await tester.tap(inRail);
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.text('Stevanus')).dy,
      lessThan(tester.getTopLeft(find.text('Kiki')).dy),
    );
    // Only where the account is in another name.
    expect(find.textContaining('Nama rekening berbeda'), findsOneWidget);
    // Only Kiki's.
    expect(find.textContaining('Saldo di bawah nol'), findsOneWidget);
    await expectLater(
      find.byType(AdminApp),
      matchesGoldenFile('goldens/withdrawals.png'),
    );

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
    await tester.tap(find.byTooltip('Salin nomor rekening').first);
    await tester.pump();
    expect(copied, '1234567891');

    expect(find.text('Catat transfer'), findsNothing); // not before approval
    await tester.tap(find.text('Setujui').first);
    await tester.pumpAndSettle();
    expect(find.text('Siap ditransfer'), findsOneWidget);
    await tester.tap(find.text('Catat transfer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Catat Rp. 15.000'));
    await tester.pumpAndSettle();
    expect(find.text('Isi nomor referensi bank'), findsOneWidget);
    final field = find.descendant(
      of: find.byType(Dialog),
      matching: find.byType(TextField),
    );
    await tester.enterText(field, 'FT1');
    await tester.tap(find.text('Catat Rp. 15.000'));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing);
    expect(find.textContaining('Ref FT1'), findsOneWidget);

    await tester.tap(find.text('Tolak'));
    await tester.pumpAndSettle();
    await tester.enterText(field, 'Nomor salah');
    await tester.tap(find.text('Tolak penarikan'));
    await tester.pumpAndSettle();
    expect(find.text('Ditolak'), findsOneWidget);
    expect(
      find.text('Tidak ada penarikan yang perlu diproses.'),
      findsOneWidget,
    );
    expect(
      find.descendant(of: inRail, matching: find.byType(Text)),
      findsNothing,
    );
    expect(
      [for (final w in balances.withdrawals) w.status],
      [WithdrawalStatus.rejected, WithdrawalStatus.paid],
    );
  });

  testWidgets('top-ups: the oldest first, with the proof; confirmed or not', (
    tester,
  ) async {
    await start(tester);
    await signedIn(tester, true);
    await tester.tap(find.text('Tinjau (2)').first); // above the withdrawals
    await tester.pumpAndSettle();
    final inRail = find.widgetWithIcon(Badge, Icons.add_card_outlined);
    expect(find.descendant(of: inRail, matching: find.text('2')), findsOne);
    expect(
      tester.getTopLeft(find.text('Stevanus')).dy,
      lessThan(tester.getTopLeft(find.text('Warung Satu')).dy),
    );
    expect(find.text('ID id-Stevanus'), findsOneWidget);
    expect(find.text('Toko'), findsOneWidget);
    expect(find.text('Tidak ada foto'), findsOneWidget); // only the shop's
    await expectLater(
      find.byType(AdminApp),
      matchesGoldenFile('goldens/top_ups.png'),
    );
    await tester.tap(find.bySemanticsLabel('Bukti transfer, perbesar'));
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsOneWidget);
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Konfirmasi').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tambah Rp. 100.000'));
    await tester.pumpAndSettle();
    expect(find.text('Isi nomor referensi bank'), findsOneWidget);
    final field = find.descendant(
      of: find.byType(Dialog),
      matching: find.byType(TextField),
    );
    await tester.enterText(field, 'FT1');
    await tester.tap(find.text('Tambah Rp. 100.000'));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing);
    expect(balances.references, ['FT1']);
    expect(find.text('Masuk saldo'), findsOneWidget);

    await tester.tap(find.text('Tolak'));
    await tester.pumpAndSettle();
    await tester.enterText(field, 'Uang belum masuk');
    await tester.tap(find.text('Tolak isi saldo'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Uang belum masuk'), findsOneWidget);
    expect(find.text('Tidak ada isi saldo yang perlu dicek.'), findsOneWidget);
    expect(
      [for (final t in balances.topUps) t.status],
      [TopUpStatus.rejected, TopUpStatus.confirmed],
    );
  });

  testWidgets('the fees: loaded, checked and saved', (tester) async {
    await start(tester);
    await signedIn(tester, true);
    await tester.tap(find.byIcon(Icons.account_balance_wallet_outlined).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pengaturan'));
    await tester.pumpAndSettle();
    Future<void> save() async {
      await tester.ensureVisible(find.text('Simpan'));
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();
    }

    expect(find.text('3000'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, '15'), '120');
    await save();
    expect(find.textContaining('dengan angka'), findsOneWidget);
    expect(app.settings.commissionRate, 0.15);
    await tester.enterText(find.widgetWithText(TextField, '120'), '12,5');
    await tester.ensureVisible(find.byType(Switch));
    await tester.tap(find.byType(Switch));
    // Not on before couriers know where to transfer to.
    await save();
    expect(find.text('Lengkapi rekening untuk isi saldo'), findsOneWidget);
    Finder field(String label) => find.descendant(
      of: find.ancestor(
        of: find.text(label),
        matching: find.byType(AdminTextField),
      ),
      matching: find.byType(TextField),
    );
    await tester.enterText(field('Bank'), 'BCA');
    await tester.enterText(field('Nomor rekening'), '99 88');
    await tester.enterText(field('Nama pemilik rekening'), 'Mapalus');
    await save();
    expect(find.textContaining('6 sampai 20 angka'), findsOneWidget);
    expect(app.settings.active, false);
    await tester.enterText(field('Nomor rekening'), '9988-776 655');
    await save();
    expect(
      app.settings,
      const BalanceSettings(
        active: true,
        serviceFee: 3000,
        commissionRate: 0.125,
        bank: 'BCA',
        accountNumber: '9988776655',
        accountOwner: 'Mapalus',
      ),
    );
  });

  test('an amount that could mean two things is refused', () {
    expect(parseRupiah(' 1.000.000 '), 1000000);
    expect(parseRupiah('50000'), 50000);
    for (final text in ['', '50.00', '50,000', '-5', '1e5', '50.0000']) {
      expect(parseRupiah(text), isNull, reason: text);
    }
  });

  testWidgets('an order nobody paid for can be closed', (tester) async {
    await start(tester);
    await signedIn(tester, true);
    await tester.tap(find.byIcon(Icons.receipt_long_outlined).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Warung Tiga'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Pelanggan tidak membayar'));
    await tester.tap(find.text('Pelanggan tidak membayar'));
    await tester.pumpAndSettle();
    expect(find.textContaining('membayar · Warung Tiga'), findsOneWidget);
    expect(find.textContaining('menerima Rp. 34.000'), findsOneWidget);
    await tester.tap(find.text('Tutup order'));
    await tester.pumpAndSettle();
    expect(orders.closed, [('c', 'Pemesan tidak membayar')]);
  });

  testWidgets('an order shows who to call, and can only be read', (
    tester,
  ) async {
    await start(tester);
    partners.shops = const [
      Partner(id: 'a', name: 'Warung Satu', phone: '+6281200000001'),
      Partner(id: 'b', name: 'Warung Dua', phone: '+6281200000003'),
    ];
    await signedIn(tester, true);
    await tester.tap(find.byIcon(Icons.receipt_long_outlined).last);
    await tester.pumpAndSettle();
    expect(find.text('+6281200000001'), findsOneWidget);
    expect(find.text('Kiki'), findsNothing);

    await tester.tap(find.text('Warung Dua'));
    await tester.pumpAndSettle();
    expect(find.text('+6281200000003'), findsOneWidget);
    expect(find.text('Kiki'), findsOneWidget);
    expect(find.text('+6281200000002'), findsOneWidget);
    expect(find.byType(AdminButton), findsNothing);

    await tester.tap(find.text('Menunggu'));
    await tester.pumpAndSettle();
    expect(find.text('Warung Dua'), findsNothing);
    expect(find.text('+6281200000001'), findsOneWidget);

    await tester.tap(find.text('Selesai'));
    await tester.pumpAndSettle();
    expect(find.text('Tidak ada order'), findsOneWidget);
  });

  testWidgets('orders as an image, in dark and then in light', (tester) async {
    await start(tester);
    await signedIn(tester, true);
    await tester.tap(find.byIcon(Icons.receipt_long_outlined).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Warung Tiga'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(AdminApp),
      matchesGoldenFile('goldens/orders_screen.png'),
    );

    await tester.tap(find.byIcon(Icons.contrast));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Terang'));
    await tester.pumpAndSettle();
    expect(storage.mode, ThemeMode.light);
    await expectLater(
      find.byType(AdminApp),
      matchesGoldenFile('goldens/orders_screen_light.png'),
    );
  });
}
