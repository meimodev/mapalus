import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapalus/app/modules/modules.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

import 'golden/golden_harness.dart';

const _maria = UserApp(id: 'maria', name: 'Maria', phone: '+6281212341234');
final _now = DateTime(2026, 1, 5, 12);

OrderApp _order(String shop, OrderStatus status, DateTime at) => OrderApp(
  id: shop,
  partnerId: shop,
  partnerName: shop,
  products: const [],
  status: status,
  lastUpdate: at,
  createdAt: at,
  orderBy: _maria,
  payment: Payment(
    id: shop,
    orderId: shop,
    method: PaymentMethod.cash,
    status: PaymentStatus.placed,
    lastUpdate: at,
    amount: 1000,
    createdAt: at,
  ),
);

/// Answers like the database: every open order, and the newest of the rest.
class _Orders extends Fake implements OrderRepo {
  final asked = <int>[];

  @override
  Stream<List<OrderApp>> readCustomerOrdersStream(
    String userId, {
    required int past,
  }) async* {
    asked.add(past);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    yield [
      for (var i = 0; i < 120 && i < past; i++)
        _order(
          'Toko $i',
          OrderStatus.finished,
          _now.subtract(Duration(days: i)),
        ),
      _order('Toko Buka', OrderStatus.accepted, DateTime(2025)),
    ];
  }
}

class _Notifications extends Fake implements NotificationRepo {
  final asked = <int>[];
  bool unread = true;

  @override
  Stream<bool> streamHasUnread(String userId) => Stream.value(unread);
  @override
  Stream<List<UserNotification>> streamNotifications(
    String userId, {
    required int limit,
  }) async* {
    asked.add(limit);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    yield [
      for (var i = 0; i < 120 && i < limit; i++)
        UserNotification(
          id: '$i',
          title: 'Kabar $i',
          body: '',
          isRead: true,
          timestamp: _now.subtract(Duration(days: i)),
        ),
    ];
  }
}

void main() {
  Future<void> pump(WidgetTester tester, Widget screen, List overrides) async {
    await setGoldenSurface(tester);
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          currentUserProvider.overrideWithValue(_maria),
          ...overrides.cast(),
        ],
        child: goldenApp(screen),
      ),
    );
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpAndSettle();
  }

  // Not scrollUntilVisible: the next part takes a moment to arrive.
  Future<void> scrollTo(WidgetTester tester, String text) async {
    for (var i = 0; i < 100 && find.text(text).evaluate().isEmpty; i++) {
      await tester.drag(find.byType(ListView), const Offset(0, -600));
      await tester.pump(const Duration(milliseconds: 60));
      await tester.pump(const Duration(milliseconds: 60));
    }
    expect(find.text(text), findsOneWidget);
    await tester.pumpAndSettle();
  }

  testWidgets('Pesanan: Aktif has every open order, Riwayat loads in parts', (
    tester,
  ) async {
    final orders = _Orders();
    await pump(tester, const OrdersScreen(), [
      orderRepoProvider.overrideWithValue(orders),
    ]);
    // Older than every other one.
    expect(find.text('Toko Buka'), findsOneWidget);
    expect(find.text('·1'), findsOneWidget);

    await tester.tap(find.text('Riwayat'));
    await tester.pumpAndSettle();
    expect(find.text('Toko 0'), findsOneWidget);
    expect(orders.asked, [51]);
    await scrollTo(tester, 'Toko 119');
    expect(orders.asked, [51, 101, 151]);
    expect(find.byType(MLoadMore), findsNothing);
  });

  testWidgets('Notifikasi loads in parts, and knows of an unread one beyond', (
    tester,
  ) async {
    final notifications = _Notifications();
    await pump(tester, const NotificationScreen(), [
      notificationRepoProvider.overrideWithValue(notifications),
    ]);
    expect(find.text('Tandai semua'), findsOneWidget);
    expect(find.text('Lebih Lama'), findsOneWidget);
    expect(notifications.asked, [51]);
    await scrollTo(tester, 'Kabar 119');
    expect(notifications.asked, [51, 101, 151]);
    expect(find.byType(MLoadMore), findsNothing);
  });
}
