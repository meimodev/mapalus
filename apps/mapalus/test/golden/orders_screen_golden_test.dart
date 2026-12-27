import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapalus/app/modules/modules.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_flutter_commons/testing.dart';

import 'golden_harness.dart';

OrderApp _order({
  required String id,
  required String partnerName,
  required List<String> productNames,
  required double total,
  required OrderStatus status,
  required int hoursAgo,
}) {
  final createdAt = clock.now().subtract(Duration(hours: hoursAgo));
  return OrderApp(
    id: id,
    partnerId: 'partner-$id',
    partnerName: partnerName,
    products: productNames
        .map(
          (name) => ProductOrder(
            product: Product(name: name, partnerId: 'partner-$id', price: 0),
            quantity: 1,
            totalPrice: 0,
          ),
        )
        .toList(),
    status: status,
    lastUpdate: createdAt,
    createdAt: createdAt,
    totalAmount: total,
    orderBy: const UserApp(
      id: 'user-001',
      name: 'Pengguna',
      phone: '0812-3456-7890',
    ),
    payment: Payment(
      id: 'pay-$id',
      orderId: id,
      method: PaymentMethod.cash,
      status: PaymentStatus.placed,
      lastUpdate: createdAt,
      amount: total,
      createdAt: createdAt,
    ),
  );
}

/// Stand-in for the live per-user stream: a fixed mix of active and
/// settled orders so both tabs render deterministically.
class _FakeOrdersNotifier extends OrdersNotifier {
  @override
  OrdersState build() {
    final orders = [
      _order(
        id: 'ORD-001',
        partnerName: 'Bakso MANTAP 99',
        productNames: ['Bakso Urat (2)', 'Mie Ayam', 'Es Teh'],
        total: 45000,
        status: OrderStatus.placed,
        hoursAgo: 1,
      ),
      _order(
        id: 'ORD-002',
        partnerName: 'Warung Sederhana',
        productNames: ['Nasi Kuning', 'Ayam Rica'],
        total: 38000,
        status: OrderStatus.accepted,
        hoursAgo: 2,
      ),
      _order(
        id: 'ORD-004',
        partnerName: 'Warung Bakso Cakalang',
        productNames: ['Mie Cakalang'],
        total: 27000,
        status: OrderStatus.finished,
        hoursAgo: 5,
      ),
    ];
    return OrdersState(orders: orders, isLoading: false);
  }
}

void main() {
  useOfflineHttp();

  testWidgets('orders hub — Aktif/Riwayat', (tester) async {
    await setGoldenSurface(tester);

    // Pin the clock so the card time labels (e.g. "Tue, 09 Jun 02:48") stay
    // stable and don't rot the golden daily.
    await withClock(Clock.fixed(DateTime(2026, 1, 1, 9)), () async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [ordersProvider.overrideWith(_FakeOrdersNotifier.new)],
          child: goldenApp(const OrdersScreen()),
        ),
      );
      await loadGoldenFonts(tester);

      await expectGoldens(
        tester,
        find.byType(OrdersScreen),
        'goldens/orders_screen',
      );
    });
  });
}
