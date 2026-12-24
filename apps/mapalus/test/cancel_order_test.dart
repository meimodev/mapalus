import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapalus/app/modules/modules.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

import 'golden/golden_harness.dart';

OrderApp _order(OrderStatus status, [String cancelReason = '']) {
  final now = DateTime(2026);
  return OrderApp(
    id: 'order',
    partnerId: 'warung',
    products: const [],
    status: status,
    cancelReason: cancelReason,
    lastUpdate: now,
    createdAt: now,
    orderBy: const UserApp(id: 'budi', name: 'Budi', phone: '+62812'),
    payment: Payment(
      id: 'order',
      orderId: 'order',
      method: PaymentMethod.cash,
      status: PaymentStatus.placed,
      lastUpdate: now,
      amount: 0,
      createdAt: now,
    ),
  );
}

class _Orders extends Fake implements OrderRepo {
  final live = StreamController<OrderApp>.broadcast();
  final canceled = <String>[];
  AppException? refuse;

  @override
  Stream<OrderApp> readOrderDetailStream(String orderId) => live.stream;

  @override
  Future<OrderApp> cancelMyOrder(String id) async {
    if (refuse case final refuse?) throw refuse;
    canceled.add(id);
    final order = _order(OrderStatus.canceled, 'Dibatalkan oleh pemesan');
    live.add(order);
    return order;
  }
}

void main() {
  useOfflineHttp();

  testWidgets('a customer cancels an order the shop has not accepted', (
    tester,
  ) async {
    await setGoldenSurface(tester);
    final orders = _Orders();
    addTearDown(orders.live.close);
    final button = find.text('Batalkan pesanan');

    Future<void> open(OrderStatus status) async {
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [orderRepoProvider.overrideWithValue(orders)],
          child: goldenApp(OrderDetailScreen(order: _order(status))),
        ),
      );
      await tester.pumpAndSettle();
      if (status == OrderStatus.placed) {
        await tester.scrollUntilVisible(button, 200);
        await tester.pumpAndSettle();
      }
    }

    Future<void> tapAndConfirm() async {
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(orders.canceled, isEmpty, reason: 'it asks first');
      await tester.tap(find.text('Lanjut'));
      await tester.pumpAndSettle();
    }

    // The shop accepted a moment earlier.
    await open(OrderStatus.placed);
    orders.refuse = const AppException('order_not_available');
    await tapAndConfirm();
    expect(find.text('Status pesanan ini sudah berubah'), findsOneWidget);

    await open(OrderStatus.placed);
    orders.refuse = null;
    await tapAndConfirm();
    expect(orders.canceled, ['order']);
    expect(button, findsNothing);
    await tester.drag(find.byType(ListView), const Offset(0, 2000));
    await tester.pumpAndSettle();
    expect(find.text('Alasan: Dibatalkan oleh pemesan'), findsOneWidget);

    await open(OrderStatus.accepted);
    await tester.drag(find.byType(ListView), const Offset(0, -2000));
    await tester.pumpAndSettle();
    expect(find.text('Total'), findsOneWidget);
    expect(button, findsNothing);
  });
}
