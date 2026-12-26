import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapalus/app/modules/modules.dart';
import 'package:mapalus/app/modules/ordering_flow/widgets/merchant_list_cards.dart';
import 'package:mapalus/app/modules/ordering_flow/widgets/widgets.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

import 'golden/golden_harness.dart';

Partner _shop(String id, [double rating = 0, Location? location]) =>
    Partner(id: id, name: 'Warung $id', rating: rating, location: location);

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
  @override
  void updateLocalNote(String note) {}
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
    _shop(
      'Ani',
      0,
      const Location(latitude: 1.4795, longitude: 124.84, place: ''),
    ),
    _shop(
      'Budi',
      4.8,
      const Location(latitude: 1.5, longitude: 124.84, place: ''),
    ),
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
    expect(find.widgetWithText(DishCard, 'Kopi Susu'), findsOneWidget);
    expect(find.widgetWithText(OutletRow, 'Warung Budi'), findsOneWidget);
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
    // A dish is listed under its shop, and the shop's name opens the shop.
    expect(find.widgetWithText(FoundMenu, 'Kopi Susu'), findsOneWidget);
    expect(find.widgetWithText(FoundMenu, 'Warung Budi'), findsOneWidget);
    expect(find.byType(FoundShop), findsNothing);
    expect(find.byType(DishCard), findsNothing);

    // Two dishes of one shop share its name.
    await tester.enterText(find.byType(EditableText), 'a');
    await tester.pumpAndSettle();
    final ani = find.widgetWithText(FoundMenu, 'Warung Ani');
    expect(ani, findsOneWidget);
    expect(
      find.descendant(of: ani, matching: find.byType(MenuRow)),
      findsNWidgets(2),
    );

    // A shop's name finds the shop alone, as a card of its own.
    await tester.enterText(find.byType(EditableText), 'warung ani');
    await tester.pumpAndSettle();
    expect(find.widgetWithText(FoundShop, 'Warung Ani'), findsOneWidget);
    expect(find.byType(FoundMenu), findsNothing);

    // Adding a dish comes back to the same search, now with the basket below it.
    expect(find.byType(MFloatingCartBar), findsNothing);
    await tester.enterText(find.byType(EditableText), 'urat');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bakso Urat'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pump();
    await tester.tap(find.textContaining('Tambah ·'));
    await tester.pumpAndSettle();
    expect(find.byType(ConsumerProductDetailScreen), findsNothing);
    expect(find.byType(StepMerchantList), findsOneWidget);
    expect(find.text('urat'), findsOneWidget);
    Finder inBar(String text) => find.descendant(
      of: find.byType(MFloatingCartBar),
      matching: find.text(text),
    );
    expect(inBar('2'), findsOneWidget);
    expect(inBar('Bakso Urat'), findsOneWidget);
    expect(inBar('Warung Ani'), findsOneWidget);
    expect(inBar('Rp. 40.000'), findsOneWidget);

    // The bar opens the basket, with its own shop's menu behind it.
    await tester.tap(find.byType(MFloatingCartBar));
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isFalse);
    expect(find.byType(StepCartReview), findsOneWidget);
    // Finding a shop and its menu count as one step, so the basket is the second.
    expect(find.text('Warung'), findsNothing);
    expect(find.text('Ringkasan'), findsOneWidget);
    expect(find.byIcon(Icons.check), findsOneWidget);
    expect(find.text('2 item'), findsOneWidget);
    expect(find.text('Warung Ani'), findsOneWidget);

    // Taking away the last one removes the dish, and that can be undone.
    await tester.tap(find.byIcon(Icons.remove_rounded));
    await tester.pumpAndSettle();
    expect(find.text('1 item'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.remove_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Keranjang kosong'), findsOneWidget);
    await tester.tap(find.text('Urungkan'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(BasketRow, 'Bakso Urat'), findsOneWidget);
    expect(find.text('1 item'), findsOneWidget);

    // The offer to undo goes away by itself.
    await tester.tap(find.byIcon(Icons.delete_outline_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Urungkan'), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    expect(find.text('Urungkan'), findsNothing);
    // The way back only slides sideways, the progress with it.
    await tester.tap(find.byType(MCircleBack));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    final header = find.widgetWithText(ShopHeader, 'Warung Ani');
    final onTheWay = tester.getTopLeft(header);
    expect(tester.getCenter(find.text('Pesan')).dx, greaterThan(400));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(header).dy, onTheWay.dy);
    expect(tester.getTopLeft(header).dx, greaterThan(onTheWay.dx));
    expect(find.text('Es Kelapa'), findsOneWidget);
    expect(find.text('Kopi Susu'), findsNothing);
  });

  testWidgets('the cards still fit with large text', (tester) async {
    await setGoldenSurface(tester);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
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
    expect(find.byType(DishCard), findsWidgets);
    await tester.enterText(find.byType(EditableText), 'a');
    await tester.pumpAndSettle();
    expect(find.byType(FoundMenu), findsWidgets);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -600));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FoundShop).first);
    await tester.pumpAndSettle();
    expect(find.byType(ShopHeader), findsOneWidget);
    await tester.tap(find.byIcon(Icons.add_rounded).first);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.remove_rounded), findsOneWidget);
    await tester.tap(find.byType(MFloatingCartBar));
    await tester.pumpAndSettle();
    expect(find.byType(BasketRow), findsOneWidget);
    expect(tester.takeException(), isNull);

    // A step name on two lines would push its circle out of the row.
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    await tester.pumpAndSettle();
    expect(
      tester.getCenter(find.text('3')).dy,
      tester.getCenter(find.text('4')).dy,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Belanja lists groceries, with no shop above them', (
    tester,
  ) async {
    await setGoldenSurface(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          orderRepoProvider.overrideWithValue(_Orders()),
          productRepoProvider.overrideWithValue(_Products()),
          partnerRepoProvider.overrideWithValue(_Partners()),
        ],
        child: goldenApp(const OrderingFlowScreen(initialType: 'grocery')),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.widgetWithText(MenuRow, 'Beras'), findsOneWidget);
    expect(find.byType(MenuRow), findsOneWidget);
    expect(find.byType(ShopHeader), findsNothing);
  });

  testWidgets(
    'a shop tells how far it is, and its page leads back to the search',
    (tester) async {
      await setGoldenSurface(tester);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            orderRepoProvider.overrideWithValue(_Orders()),
            productRepoProvider.overrideWithValue(_Products()),
            partnerRepoProvider.overrideWithValue(_Partners()),
            myLocationProvider.overrideWith(
              (_) async =>
                  const Location(latitude: 1.475, longitude: 124.84, place: ''),
            ),
          ],
          child: goldenApp(const OrderingFlowScreen(initialType: 'food')),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.widgetWithText(OutletRow, '500 m'), findsOneWidget);
      expect(find.widgetWithText(OutletRow, '2.8 km'), findsOneWidget);

      await tester.enterText(find.byType(EditableText), 'urat');
      await tester.pumpAndSettle();
      expect(find.widgetWithText(FoundMenu, '500 m'), findsOneWidget);
      await tester.tap(find.text('Warung Ani'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(ShopHeader, '500 m'), findsOneWidget);
      // The progress starts at the basket.
      expect(find.text('Ringkasan'), findsNothing);

      await tester.tap(find.byType(MCircleBack));
      await tester.pumpAndSettle();
      expect(find.text('urat'), findsOneWidget);
      expect(find.widgetWithText(FoundMenu, 'Bakso Urat'), findsOneWidget);
    },
  );
}
