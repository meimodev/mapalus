import 'package:clock/clock.dart';
import 'package:mapalus/app/modules/orders/orders_state.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'orders_controller.g.dart';

@riverpod
class OrdersNotifier extends _$OrdersNotifier {
  @override
  OrdersState build() {
    final dummyOrders = _generateDummyOrders();
    return OrdersState(
      orders: dummyOrders,
      tempOrders: dummyOrders,
      isLoading: false,
    );
  }

  List<OrderApp> _generateDummyOrders() {
    return [
      _makeOrder(
        id: '#ORD-001',
        partnerName: 'Bakso MANTAP 99',
        productNames: ['Bakso Urat (2)', 'Mie Ayam', 'Es Teh'],
        total: 45000,
        status: OrderStatus.placed,
        hoursAgo: 1,
      ),
      _makeOrder(
        id: '#ORD-002',
        partnerName: 'Warung Sederhana',
        productNames: ['Nasi Kuning', 'Ayam Rica', 'Es Jeruk'],
        total: 38000,
        status: OrderStatus.accepted,
        hoursAgo: 2,
      ),
      _makeOrder(
        id: '#ORD-003',
        partnerName: 'Rumah Makan Padang',
        productNames: ['Nasi Padang', 'Rendang', 'Sayur Nangka', 'Teh Manis'],
        total: 52000,
        status: OrderStatus.delivered,
        hoursAgo: 3,
      ),
      _makeOrder(
        id: '#ORD-004',
        partnerName: 'Warung Bakso Cakalang',
        productNames: ['Mie Cakalang', 'Perkedel Jagung'],
        total: 27000,
        status: OrderStatus.finished,
        hoursAgo: 5,
      ),
      _makeOrder(
        id: '#ORD-005',
        partnerName: 'Warung Tinutuan',
        productNames: ['Tinutuan', 'Ikan Asin', 'Sambal'],
        total: 32000,
        status: OrderStatus.canceled,
        hoursAgo: 8,
      ),
      _makeOrder(
        id: '#ORD-006',
        partnerName: 'Sembako Murah Jaya',
        productNames: ['Beras 5kg', 'Minyak Goreng 1L', 'Telur 1/2 Kg'],
        total: 65000,
        status: OrderStatus.placed,
        hoursAgo: 12,
      ),
    ];
  }

  OrderApp _makeOrder({
    required String id,
    required String partnerName,
    required List<String> productNames,
    required double total,
    required OrderStatus status,
    required int hoursAgo,
  }) {
    final now = clock.now();
    final createdAt = now.subtract(Duration(hours: hoursAgo));

    return OrderApp(
      id: id,
      products: productNames
          .map(
            (name) => ProductOrder(
              product: Product(name: name, partnerId: partnerName, price: 0),
              quantity: 1,
              totalPrice: 0,
            ),
          )
          .toList(),
      partnerId: partnerName,
      status: status,
      lastUpdate: createdAt.add(const Duration(minutes: 15)),
      createdAt: createdAt,
      note: '',
      orderBy: const UserApp(
        documentId: 'user-001',
        name: 'Pengguna',
        phone: '0812-3456-7890',
        uid: 'uid-001',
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

  void onChangeFilterActiveIndex(OrderStatus? status) {
    if (status == null) {
      state = state.copyWith(orders: state.tempOrders, activeFilter: null);
      return;
    }
    if (state.tempOrders.length != state.orders.length) {
      state = state.copyWith(orders: state.tempOrders);
    }
    state = state.copyWith(
      orders: state.orders
          .where((element) => element.status == status)
          .toList(),
      activeFilter: status,
    );
  }
}
