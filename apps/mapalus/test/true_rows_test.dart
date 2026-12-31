import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapalus/app/modules/modules.dart';
import 'package:mapalus/shared/app_router.dart';
import 'package:mapalus/shared/shared.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

import 'golden/golden_harness.dart';

const _budi = UserApp(id: 'budi', name: 'Budi', phone: '+62812');

OrderApp _order(String shop, [List<String> foods = const []]) {
  final now = DateTime(2026);
  return OrderApp(
    id: shop,
    partnerId: shop,
    partnerName: shop,
    products: [
      for (final food in foods)
        ProductOrder(
          product: Product(id: food, name: food),
          quantity: 1,
        ),
    ],
    status: OrderStatus.finished,
    lastUpdate: now,
    createdAt: now,
    orderBy: _budi,
    payment: Payment(
      id: shop,
      orderId: shop,
      method: PaymentMethod.cash,
      status: PaymentStatus.placed,
      lastUpdate: now,
      amount: 0,
      createdAt: now,
    ),
  );
}

class _Auth extends Fake implements AuthRepo {
  @override
  Duration get codeWait => Duration.zero;
}

class _Users extends Fake implements UserRepo {
  @override
  Session get session => const Session(SessionStatus.guest);
  @override
  Stream<Session> get sessionStream => const Stream.empty();
}

class _TwoOrders extends OrdersNotifier {
  @override
  OrdersState build() =>
      OrdersState(orders: [_order('Toko baru'), _order('Toko lama')]);
}

class _NoOrders extends OrdersNotifier {
  @override
  OrdersState build() => const OrdersState();
}

class _Ratings extends Fake implements OrderRepo {
  final sent = <(Map<String, int>, double, List<String>)>[];

  @override
  Future<OrderApp> rateOrder(
    String id, {
    required Map<String, int> productRates,
    double driverRate = 0,
    List<String> tags = const [],
    String message = '',
  }) async {
    sent.add((productRates, driverRate, tags));
    return _order(id);
  }
}

class _FirstRun extends OnboardingNotifier {
  @override
  bool build() => false;
  @override
  Future<void> markSeen() async => state = true;
}

Widget _app(WidgetRef ref) => ScreenUtilInit(
  designSize: kGoldenSurface,
  builder: (_, _) => MaterialApp.router(
    theme: appDarkTheme,
    routerConfig: ref.watch(appRouterProvider),
  ),
);

void main() {
  useOfflineHttp();

  testWidgets('home shows the last order, or nothing without one', (
    tester,
  ) async {
    await setGoldenSurface(tester);
    for (final orders in [_TwoOrders.new, _NoOrders.new]) {
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            currentUserProvider.overrideWithValue(_budi),
            hasUnreadNotificationProvider.overrideWith(
              (ref) => Stream.value(false),
            ),
            ordersProvider.overrideWith(orders),
          ],
          child: goldenApp(const HomeScreen()),
        ),
      );
      await tester.pumpAndSettle();
      final any = orders == _TwoOrders.new;
      expect(find.text('Toko baru'), any ? findsOneWidget : findsNothing);
      expect(
        find.text('PESANAN TERAKHIR'),
        any ? findsOneWidget : findsNothing,
      );
      expect(find.text('Toko lama'), findsNothing);
    }
  });

  testWidgets('every service but food says it is coming soon', (tester) async {
    await setGoldenSurface(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProvider.overrideWithValue(null),
          hasUnreadNotificationProvider.overrideWith(
            (ref) => Stream.value(false),
          ),
        ],
        child: Consumer(builder: (_, ref, _) => _app(ref)),
      ),
    );
    await tester.pumpAndSettle();
    for (final label in ['Belanja', 'Laundry', 'Antar Kota']) {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      expect(find.text('$label,\nsegera hadir.'), findsOneWidget);
      await tester.tap(find.text('Kembali ke Beranda'));
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
    }
  });

  testWidgets('the coming-soon text fits a small phone with large text', (
    tester,
  ) async {
    await setGoldenSurface(tester, surfaceSize: const Size(320, 568));
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    for (final service in ComingSoonService.values) {
      await tester.pumpWidget(goldenApp(ComingSoonScreen(service: service)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('going home from another page can open the orders tab', (
    tester,
  ) async {
    await setGoldenSurface(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProvider.overrideWithValue(_budi),
          hasUnreadNotificationProvider.overrideWith(
            (ref) => Stream.value(false),
          ),
          ordersProvider.overrideWith(_TwoOrders.new),
        ],
        child: Consumer(builder: (_, ref, _) => _app(ref)),
      ),
    );
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(MainHomeScreen)),
    );
    final router = container.read(appRouterProvider);
    unawaited(router.pushNamed(Routes.intercity));
    await tester.pumpAndSettle();
    expect(find.byType(MainHomeScreen), findsNothing);

    // What "Lihat pesanan saya" does.
    container.read(homeTabProvider.notifier).open(HomeTabNotifier.orders);
    router.goNamed('home');
    await tester.pumpAndSettle();
    expect(find.byType(OrdersScreen), findsOneWidget);
  });

  testWidgets('"Saya sudah punya akun" opens sign-in, with home behind it', (
    tester,
  ) async {
    await setGoldenSurface(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepoProvider.overrideWithValue(_Auth()),
          userRepoProvider.overrideWithValue(_Users()),
          onboardingSeenProvider.overrideWith(_FirstRun.new),
        ],
        child: Consumer(builder: (_, ref, _) => _app(ref)),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Saya sudah punya akun'));
    await tester.pumpAndSettle();
    expect(find.byType(SigningScreen), findsOneWidget);
    Navigator.of(tester.element(find.byType(SigningScreen))).pop();
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('a rating starts empty and cannot be sent without stars', (
    tester,
  ) async {
    await setGoldenSurface(tester);
    final repo = _Ratings();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [orderRepoProvider.overrideWithValue(repo)],
        child: goldenApp(
          OrderRatingScreen(order: _order('Toko', ['Nasi', 'Soto'])),
        ),
      ),
    );
    expect(find.byIcon(Icons.star_rounded), findsNothing);
    await tester.tap(find.text('Kirim ulasan'));
    await tester.pumpAndSettle();
    expect(repo.sent, isEmpty);

    // Three stars for the second one, none for the first.
    await tester.tap(find.byIcon(Icons.star_outline_rounded).at(5 + 2));
    await tester.pump();
    await tester.tap(find.text('Kirim ulasan'));
    await tester.pumpAndSettle();
    final (stars, driverRate, tags) = repo.sent.single;
    expect(stars, {'Soto': 3});
    expect((driverRate, tags.length), (0, 0));
  });
}
