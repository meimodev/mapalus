import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapalus/app/modules/modules.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

import 'golden/golden_harness.dart';

class _Orders extends Fake implements OrderRepo {
  final sent = <OrderApp>[];
  final answers = <Object>[];
  List<ProductOrder> basket = [];

  @override
  Stream<List<ProductOrder>?> exposeLocalProductOrders() =>
      const Stream.empty();
  @override
  Future<List<ProductOrder>> readLocalProductOrders() async => basket;
  @override
  void updateLocalProductOrders(List<ProductOrder> orders) => basket = orders;
  @override
  Future<String> readLocalNote() async => 'tidak pedas';
  @override
  void updateLocalNote(String note) {}
  @override
  void clearLocalNote() {}
  @override
  void clearLocalProductOrders() => basket = [];
  @override
  Future<OrderApp> createOrder(PostOrderRequest req) async {
    sent.add(req.order);
    final answer = answers.removeAt(0);
    return answer is OrderApp ? answer : throw answer;
  }
}

class _Products extends Fake implements ProductRepo {
  Product _product(String shop, ProductType type, String name, double price) =>
      Product(
        id: '$shop-$name',
        partnerId: shop,
        type: type,
        name: name,
        price: price,
        weight: 1000,
        status: ProductStatus.available,
      );

  @override
  Future<List<Product>> readProducts(GetProductRequest req) async => [
    _product('warung', ProductType.food, 'Tinutuan', 18000),
    _product('kilat', ProductType.laundry, 'Setrika saja', 6000),
    _product('kilat', ProductType.laundry, 'Express', 20000),
    _product('bersih', ProductType.laundry, 'Cuci kering', 8000),
  ];
}

class _Partners extends Fake implements PartnerRepo {
  final shops = [
    for (final id in ['warung', 'kilat', 'bersih'])
      Partner.fromJson({
        'id': id,
        'name': 'Toko $id',
        'location': {'latitude': 1.48, 'longitude': 124.85, 'place': id},
      }),
  ];

  @override
  Future<List<Partner>> readPartnersForHome() async => shops;
  @override
  Future<Partner?> fetchPartner(String id) async =>
      shops.firstWhere((shop) => shop.id == id);
}

class _App extends Fake implements AppRepo {
  @override
  Future<DeliveryModifiers?> getDeliveryModifiers() async =>
      DeliveryModifiers.fromJson({
        'distance_price': 2000,
        'distance_unit': 1,
        'weight_price': 1000,
        'weight_unit': 1000,
      });
  @override
  Future<List<DeliveryTime>> getDeliveryTimes() async =>
      DeliveryTimeConfig.fallback().toDeliveryTimes();
}

void main() {
  useOfflineHttp();

  for (final firstOneArrived in [false, true]) {
    testWidgets('laundry: pick a shop, then a price change and a lost answer'
        '${firstOneArrived ? ' to an order that did arrive' : ''}', (
      tester,
    ) async {
      await setGoldenSurface(tester);
      final orders = _Orders();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentUserProvider.overrideWithValue(
              const UserApp(id: 'budi', name: 'Budi', phone: '+62812'),
            ),
            orderRepoProvider.overrideWithValue(orders),
            productRepoProvider.overrideWithValue(_Products()),
            partnerRepoProvider.overrideWithValue(_Partners()),
            appRepoProvider.overrideWithValue(_App()),
          ],
          child: goldenApp(const OrderingFlowScreen(initialType: 'laundry')),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Toko warung'), findsNothing);
      await tester.tap(find.text('Toko kilat'));
      await tester.pumpAndSettle();
      expect(find.text('Cuci kering'), findsNothing);
      await tester.tap(find.text('Express'));
      await tester.enterText(find.byType(TextField), '2,5');
      await tester.tap(find.text('Lanjut ke penjemputan'));
      await tester.pumpAndSettle();

      // The map and the slot sheet need a device, so choose behind them.
      final container = ProviderScope.containerOf(
        tester.element(find.byType(OrderingFlowScreen)),
      );
      final summary = container.read(orderSummaryProvider.notifier);
      final slots = container.read(orderSummaryProvider).value!.deliveryTimes;
      summary.onSelectedDeliveryLocation(
        const Location(latitude: 1.48, longitude: 124.85, place: 'Rumah'),
      );
      summary.onSelectedDeliveryTime(slots.last, 'nanti');
      summary.onSelectedPayment(PaymentMethod.cash, 'Tunai');
      await tester.pump();

      orders.answers.addAll([
        const AppException('price_changed', detail: '61000'),
        const AppException('network'),
      ]);
      await tester.tap(find.text('Pesan sekarang'));
      await tester.pumpAndSettle();
      expect(orders.sent.single.products.single.totalPrice, 50000);
      expect(orders.sent.single.partnerName, 'Toko kilat');
      expect(orders.sent.single.note, '');
      expect(find.textContaining('Rp. 61.000'), findsOneWidget);

      await tester.tap(find.text('Pesan dengan harga baru'));
      await tester.pumpAndSettle();
      expect(orders.sent.last.totalAmount, 61000);
      expect(find.textContaining('Koneksi internet'), findsOneWidget);

      if (firstOneArrived) {
        // The server answers with what it already had, before the change.
        orders.answers.add(orders.sent.last.copyWith(totalAmount: 50000));
        await tester.tap(find.text('Coba lagi'));
        await tester.pumpAndSettle();
        expect(find.text('Pesanan berhasil dibuat!'), findsNothing);
        expect(find.text('Pesanan sudah terkirim sebelumnya'), findsOneWidget);
        expect(find.textContaining('Rp. 50.000'), findsOneWidget);
        return;
      }
      orders.answers.add(orders.sent.last);
      await tester.tap(find.text('Coba lagi'));
      await tester.pumpAndSettle();
      expect(find.text('Pesanan berhasil dibuat!'), findsOneWidget);
      expect({for (final order in orders.sent) order.id}, hasLength(1));
      expect(orders.basket, isEmpty);
    });
  }
}
