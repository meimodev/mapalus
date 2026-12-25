import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapalus/app/modules/modules.dart';
import 'package:mapalus/app/modules/ordering_flow/widgets/consumer_product_detail_screen.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

import 'golden/golden_harness.dart';

Partner _shop(String id, [double rating = 0]) =>
    Partner(id: id, name: 'Warung $id', rating: rating);

Product _food(
  String shop,
  String name, {
  String category = '',
  String image = '',
  ProductType type = ProductType.food,
}) => Product(
  id: '$shop-$name',
  partnerId: shop,
  name: name,
  category: category,
  image: image,
  type: type,
  price: 20000,
  stockCount: 5,
  status: ProductStatus.available,
);

class _Orders extends Fake implements OrderRepo {
  @override
  Stream<List<ProductOrder>?> exposeLocalProductOrders() =>
      const Stream.empty();
  @override
  Future<List<ProductOrder>> readLocalProductOrders() async => [];
  @override
  void updateLocalProductOrders(List<ProductOrder> orders) {}
  @override
  Future<String> readLocalNote() async => '';
  @override
  void clearLocalNote() {}
}

class _Products extends Fake implements ProductRepo {
  @override
  Future<List<Product>> readProducts(GetProductRequest req) async => [
    _food('Ani', 'Bakso Urat', category: 'Bakso'),
    _food('Ani', 'Es Kelapa', category: 'Minuman'),
    _food('Budi', 'Kopi Susu', category: 'Kopi'),
    _food('Ani', 'Beras', category: 'Sembako', type: ProductType.grocery),
  ];
}

class _Partners extends Fake implements PartnerRepo {
  @override
  Future<List<Partner>> readPartnersForHome() async => [
    _shop('Ani'),
    _shop('Budi', 4.8),
  ];
}

void main() {
  useOfflineHttp();

  test('the best rated shop leads, and no shop fills the list', () {
    final state = FoodState(
      partners: [_shop('C'), _shop('B'), _shop('A', 4.5), _shop('sembako', 5)],
      products: [
        _food('A', 'Ayam'),
        _food('A', 'Zuppa', image: 'https://example.com/z.jpg'),
        _food('A', 'Bebek'),
        _food('B', 'Mie'),
        _food('C', 'Nasi'),
        _food('sembako', 'Beras', type: ProductType.grocery),
      ],
    );
    expect(state.shopsFor(ProductType.food).map((s) => s.id), ['A', 'B', 'C']);
    expect(state.foods.map((f) => f.name), [
      'Zuppa', // the one with a photo
      'Mie',
      'Nasi',
      'Ayam',
      'Bebek',
    ]);
    expect(const FoodState().foods, isEmpty);
  });

  testWidgets('Makanan opens with recommendations, then searches by category '
      'and name', (tester) async {
    await setGoldenSurface(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          orderRepoProvider.overrideWithValue(_Orders()),
          productRepoProvider.overrideWithValue(_Products()),
          partnerRepoProvider.overrideWithValue(_Partners()),
        ],
        child: goldenApp(const OrderingFlowScreen(initialType: 'food')),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Rekomendasi makanan'), findsOneWidget);
    expect(find.text('Rekomendasi warung'), findsOneWidget);
    expect(find.text('Kopi Susu'), findsOneWidget);
    expect(find.text('Beras'), findsNothing);
    expect(find.widgetWithText(MChip, 'Sembako'), findsNothing);

    await tester.tap(find.widgetWithText(MChip, 'Bakso'));
    await tester.pumpAndSettle();
    expect(find.text('Rekomendasi makanan'), findsNothing);
    expect(find.text('Bakso Urat'), findsOneWidget);
    expect(find.text('Kopi Susu'), findsNothing);
    expect(find.text('Warung Budi'), findsNothing);

    await tester.enterText(find.byType(EditableText), 'kopi');
    await tester.pumpAndSettle();
    expect(find.text('Belum ada makanan atau warung'), findsOneWidget);
    await tester.tap(find.widgetWithText(MChip, 'Semua'));
    await tester.pumpAndSettle();
    expect(find.text('Kopi Susu'), findsOneWidget);

    // A shop's name finds the shop alone, so its card is the only one.
    await tester.enterText(find.byType(EditableText), 'warung ani');
    await tester.pumpAndSettle();
    expect(find.widgetWithText(MCard, 'Warung Ani'), findsOneWidget);
    expect(find.text('Bakso Urat'), findsNothing);

    // A dish opens on top of its own shop's menu.
    await tester.enterText(find.byType(EditableText), 'urat');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bakso Urat'));
    await tester.pumpAndSettle();
    expect(find.byType(ConsumerProductDetailScreen), findsOneWidget);
    Navigator.of(
      tester.element(find.byType(ConsumerProductDetailScreen)),
    ).pop();
    await tester.pumpAndSettle();
    expect(find.text('Es Kelapa'), findsOneWidget);
    expect(find.text('Kopi Susu'), findsNothing);
  });
}
