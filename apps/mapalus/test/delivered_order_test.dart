import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapalus/app/modules/modules.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

import 'golden/golden_harness.dart';

OrderApp _order(OrderStatus status) {
  final now = DateTime(2026);
  return OrderApp(
    id: status.name,
    partnerId: 'warung',
    products: const [],
    status: status,
    lastUpdate: now,
    createdAt: now,
    orderBy: const UserApp(id: 'budi', name: 'Budi', phone: '+62812'),
    payment: Payment(
      id: status.name,
      orderId: status.name,
      method: PaymentMethod.cash,
      status: PaymentStatus.placed,
      lastUpdate: now,
      amount: 0,
      createdAt: now,
    ),
    delivery: OrderDelivery(
      id: status.name,
      orderId: status.name,
      weight: 1,
      price: 0,
      distance: 1,
      status: DeliveryStatus.values.first,
      selectedTime: DeliveryTime(
        id: 'now',
        available: true,
        discount: 0,
        name: DeliveryTimeName.now,
        start: now,
        end: now,
      ),
      selectedDate: now,
      lastUpdate: now,
      destination: const Location(
        latitude: 1.48,
        longitude: 124.85,
        place: 'Rumah',
      ),
    ),
  );
}

class _Orders extends Fake implements OrderRepo {
  @override
  Stream<OrderApp> readOrderDetailStream(String orderId) =>
      const Stream.empty();
}

class _OrderList extends OrdersNotifier {
  @override
  OrdersState build() =>
      OrdersState(orders: [_order(OrderStatus.delivered)], isLoading: false);
}

void main() {
  useOfflineHttp();

  testWidgets('a delivered order is not shown as still on the way', (
    tester,
  ) async {
    await setGoldenSurface(tester);
    Future<void> open(Widget screen) async {
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            orderRepoProvider.overrideWithValue(_Orders()),
            ordersProvider.overrideWith(_OrderList.new),
          ],
          child: goldenApp(screen),
        ),
      );
      await tester.pumpAndSettle();
    }

    await open(OrderDetailScreen(order: _order(OrderStatus.inTransit)));
    expect(find.textContaining('dalam perjalanan'), findsNWidgets(2));
    expect(find.text('Lacak di peta'), findsOneWidget);

    // The page's heading and its status steps.
    await open(OrderDetailScreen(order: _order(OrderStatus.delivered)));
    expect(find.text('Pesanan telah diantar'), findsNWidgets(2));
    expect(find.textContaining('perjalanan'), findsNothing);
    expect(find.textContaining('menuju lokasi'), findsNothing);
    expect(find.text('Lacak di peta'), findsNothing);

    await open(const OrdersScreen());
    expect(find.text('Telah diantar'), findsOneWidget);
    expect(find.textContaining('perjalanan'), findsNothing);
  });
}
