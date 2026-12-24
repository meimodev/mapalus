import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:super_admin/app/auth/sign_in_screen.dart';
import 'package:super_admin/app/modules/dashboard_screen.dart';
import 'package:super_admin/app/modules/driver_approval_screen.dart'
    show pendingDriversProvider;
import 'package:super_admin/main.dart';
import 'package:super_admin/shared/admin_widgets.dart';

const _account = AuthAccount(uid: 'ops', email: 'ops@example.com');

class _Session extends CurrentSession {
  @override
  Session build() => const Session(SessionStatus.loading);
  void set(Session session) => state = session;
}

class _Users extends Fake implements UserRepo {
  Object answer = true;
  @override
  Future<void> reload() async {} // the session comes back the same
  @override
  Future<bool> isAdmin() async =>
      answer is bool ? answer as bool : throw answer;
}

class _Auth extends Fake implements AuthRepo {}

class _Partners extends Fake implements PartnerRepo {
  final created = <(Partner, String?, String?)>[];
  var opened = 0;
  List<Partner> shops = const [];
  @override
  Stream<List<Partner>> watchPartners() {
    opened++;
    return Stream.value(shops);
  }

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

/// Has only the read: any step on an order would throw.
class _Orders extends Fake implements OrderRepo {
  @override
  Stream<List<OrderApp>> readOrdersStream(GetOrdersRequest req) =>
      Stream.value([
        _order('a', 'Warung Satu', OrderStatus.placed),
        _order('b', 'Warung Dua', OrderStatus.claimed).copyWith(
          driverName: 'Kiki',
          driverPhone: '+6281200000002',
          fulfillment: FulfillmentType.needsDriver,
        ),
      ]);
}

OrderApp _order(String id, String shop, OrderStatus status) => OrderApp(
  id: id,
  products: const [],
  partnerId: id,
  partnerName: shop,
  status: status,
  lastUpdate: DateTime.now(),
  createdAt: DateTime.now(),
  orderBy: const UserApp(id: 'budi', name: 'Budi', phone: '+6281200000009'),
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

void main() {
  late _Session session;
  late _Users users;
  late _Partners partners;

  Future<void> start(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    session = _Session();
    users = _Users();
    partners = _Partners();
    await tester.pumpWidget(
      ProviderScope(
        retry: retryNetwork,
        overrides: [
          currentSessionProvider.overrideWith(() => session),
          userRepoProvider.overrideWithValue(users),
          authRepoProvider.overrideWithValue(_Auth()),
          partnerRepoProvider.overrideWithValue(partners),
          orderRepoProvider.overrideWithValue(_Orders()),
          pendingDriversProvider.overrideWith(
            (ref) => Stream.error(const AppException('unknown')),
          ),
          recentOrdersProvider.overrideWith((ref) => Stream.value(const [])),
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
    await tester.tap(find.byIcon(Icons.storefront_outlined).first);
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

  testWidgets('an order shows who to call, and can only be read', (
    tester,
  ) async {
    await start(tester);
    partners.shops = const [
      Partner(id: 'a', name: 'Warung Satu', phone: '+6281200000001'),
      Partner(id: 'b', name: 'Warung Dua', phone: '+6281200000003'),
    ];
    await signedIn(tester, true);
    await tester.tap(find.byIcon(Icons.receipt_long_outlined).first);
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
}
