import 'package:flutter_test/flutter_test.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

final _now = DateTime(2026);

OrderApp _order(double latitude, [OrderStatus status = OrderStatus.placed]) =>
    OrderApp(
      id: 'a',
      products: const [],
      partnerId: 'p',
      status: status,
      lastUpdate: _now,
      createdAt: _now,
      orderBy: const UserApp(id: 'b', name: 'Budi', phone: '+62812'),
      payment: Payment(
        id: 'a',
        orderId: 'a',
        method: PaymentMethod.cash,
        status: PaymentStatus.placed,
        lastUpdate: _now,
        createdAt: _now,
        amount: 1,
      ),
      delivery: OrderDelivery(
        id: 'a',
        orderId: 'a',
        weight: 1,
        price: 1,
        distance: 1,
        status: DeliveryStatus.placed,
        selectedTime: DeliveryTimeConfig.fallback().toDeliveryTimes().first,
        selectedDate: _now,
        lastUpdate: _now,
        destination: Location(
          latitude: latitude,
          longitude: 124.9,
          place: 'Rumah',
        ),
      ),
    );

void main() {
  test('a map point the database shortened is still the same order', () {
    final sent = _order(1.3020014990764123);
    expect(_order(1.30200149907641).sameContentsAs(sent), isTrue);
    expect(_order(1.3021).sameContentsAs(sent), isFalse);
  });

  test('an order splits into what each side gets', () {
    const product = Product(id: 'n', name: 'Nasi', price: 9999);
    final order = _order(1).copyWith(
      products: const [
        ProductOrder(product: product, quantity: 1, totalPrice: 10010),
        ProductOrder(product: product, quantity: 1, totalPrice: 20000),
      ],
      deliveryFee: 5000,
      serviceFee: 3000,
      commissionRate: 0.15,
      totalAmount: 35000,
    );
    expect(order.foodPrice, 30010);
    expect(order.commission, 4502); // 4501.5, rounded as the database does
    expect(order.shopIncome, 25508);
    final odd = order.copyWith(
      products: const [
        ProductOrder(product: product, quantity: 1, totalPrice: 180),
      ],
      commissionRate: 0.175,
    );
    expect(odd.commission, 32);
    expect(order.discount, 3010);
  });

  test('money and percentages read right', () {
    // A whole number, which is also what 2.0 looks like on the web.
    expect(2.toStringWithoutPointZeroTrail(), '2');
    expect(2.0.toStringWithoutPointZeroTrail(), '2');
    expect(1.5.toStringWithoutPointZeroTrail(), '1.5');
    expect((-5000).formatBalance(), '-Rp. 5.000');
    expect(5000.formatBalance(plus: true), '+Rp. 5.000');
    expect(0.formatBalance(), 'Rp. 0');
    expect(formatPercent(0.07), '7');
    expect(formatPercent(0.125), '12,5');
    expect(
      const BalanceSettings(serviceFee: 3000).chargedServiceFee,
      0, // switched off
    );
    expect(
      const AppException('balance_too_low', detail: '16000').message,
      'Saldo kurang Rp. 16.000',
    );
  });

  test('cash counts as paid once delivered', () {
    PaymentStatus of(OrderStatus status) => _order(1, status).paymentStatus;
    expect(of(OrderStatus.inTransit), PaymentStatus.placed);
    expect(of(OrderStatus.delivered), PaymentStatus.delivered);
    expect(of(OrderStatus.finished), PaymentStatus.delivered);
    expect(of(OrderStatus.canceled), PaymentStatus.canceled);
    expect(of(OrderStatus.rejected), PaymentStatus.canceled);
  });
}
