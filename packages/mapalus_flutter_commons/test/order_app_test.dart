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

  test('cash counts as paid once delivered', () {
    PaymentStatus of(OrderStatus status) => _order(1, status).paymentStatus;
    expect(of(OrderStatus.inTransit), PaymentStatus.placed);
    expect(of(OrderStatus.delivered), PaymentStatus.delivered);
    expect(of(OrderStatus.finished), PaymentStatus.delivered);
    expect(of(OrderStatus.canceled), PaymentStatus.canceled);
    expect(of(OrderStatus.rejected), PaymentStatus.canceled);
  });
}
