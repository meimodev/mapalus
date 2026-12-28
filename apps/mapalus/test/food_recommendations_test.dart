import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapalus/app/modules/modules.dart';
import 'package:mapalus/app/modules/ordering_flow/widgets/merchant_list_cards.dart';
import 'package:mapalus/app/modules/ordering_flow/widgets/merchant_list_loading.dart';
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

class _ClosedPartner extends Fake implements PartnerRepo {
  @override
  Future<List<Partner>> readPartnersForHome() async => [
    _shop('Ani').copyWith(
      openHour: '08:00',
      closeHour: '08:00',
      dayHours: {6: (open: '09:00', close: '15:00')},
      openOverride: false,
      overrideUntil: DateTime.now().add(const Duration(seconds: 30)),
    ),
  ];
}

/// Answers when the test says so.
class _SlowPartners extends Fake implements PartnerRepo {
  final answer = Completer<List<Partner>>();
  @override
  Future<List<Partner>> readPartnersForHome() => answer.future;
}

class _App extends Fake implements AppRepo {
  @override
  Future<BalanceSettings> getBalanceSettings() async => const BalanceSettings();
  @override
  Future<DeliveryModifiers?> getDeliveryModifiers() async => null;
  @override
  Future<List<DeliveryTime>> getDeliveryTimes() async => slots;
  List<DeliveryTime> slots = const [];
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

  test('a closed shop comes last, and so does all of its food', () {
    final state = FoodState(
      partners: [_shop('A', 5).copyWith(openOverride: false), _shop('B')],
      products: [_food('A', 'Ayam'), _food('B', 'Mie'), _food('B', 'Nasi')],
    );
    expect(state.shopsFor(ProductType.food).map((s) => s.id), ['B', 'A']);
    expect(state.foods.map((f) => f.name), ['Mie', 'Nasi', 'Ayam']);
  });

  testWidgets('a closed shop shows its menu and week, and sells for later', (
    tester,
  ) async {
    final app = _App();
    await setGoldenSurface(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProvider.overrideWithValue(null),
          orderRepoProvider.overrideWithValue(_Orders()),
          productRepoProvider.overrideWithValue(_Products()),
          partnerRepoProvider.overrideWithValue(_ClosedPartner()),
          appRepoProvider.overrideWithValue(app),
          myLocationProvider.overrideWith((_) async => null),
        ],
        child: goldenApp(const OrderingFlowScreen(initialType: 'food')),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Tutup · Warung Ani'), findsWidgets);
    await tester.tap(find.widgetWithText(OutletRow, 'Warung Ani'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Lihat jadwal'));
    await tester.pumpAndSettle();
    expect(find.text('Jam buka toko'), findsOneWidget);
    expect(find.text('Buka 24 jam'), findsNWidgets(6));
    expect(find.text('09:00 – 15:00'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.add_rounded).first);
    await tester.pumpAndSettle();
    expect(find.textContaining('Belum bisa menerima pesanan'), findsOneWidget);
    expect(find.byType(MFloatingCartBar), findsNothing);

    app.slots = [
      DeliveryTime(
        id: 'noon',
        name: DeliveryTimeName.noon,
        available: true,
        discount: 0,
        start: DateTime(2026),
        end: DateTime(2026, 1, 1, 23, 59),
      ),
    ];
    await tester.tap(find.byIcon(Icons.add_rounded).first);
    await tester.pumpAndSettle();
    expect(find.textContaining('Pesananmu diantar nanti'), findsOneWidget);
    expect(find.byType(MFloatingCartBar), findsOneWidget);
  });

  testWidgets('Makanan opens with recommendations, then searches by category '
      'and name', (tester) async {
    await setGoldenSurface(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProvider.overrideWithValue(null),
          orderRepoProvider.overrideWithValue(_Orders()),
          productRepoProvider.overrideWithValue(_Products()),
          partnerRepoProvider.overrideWithValue(_Partners()),
          myLocationProvider.overrideWith((_) async => null),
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
    expect(find.text('Sembako'), findsNothing);

    await tester.tap(find.text('Bakso'));
    await tester.pumpAndSettle();
    expect(find.text('Rekomendasi makanan'), findsNothing);
    expect(find.text('Bakso Urat'), findsOneWidget);
    expect(find.text('Kopi Susu'), findsNothing);
    expect(find.text('Warung Budi'), findsNothing);

    // A search slides the tabs away and looks through every kind, not just Bakso.
    final tabs = find.byType(AnimatedAlign, skipOffstage: false);
    final height = tester.getSize(tabs).height;
    await tester.enterText(find.byType(EditableText), 'kopi');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 125));
    expect(
      tester.getSize(tabs).height,
      allOf(greaterThan(0), lessThan(height)),
    );
    await tester.pumpAndSettle();
    expect(tester.getSize(tabs).height, 0);
    expect(find.text('Semua'), findsNothing);
    expect(find.text('Kopi Susu'), findsOneWidget);

    // Clearing it brings them back, with Bakso still picked.
    await tester.enterText(find.byType(EditableText), '');
    await tester.pumpAndSettle();
    expect(tester.getSize(tabs).height, height);
    expect(find.text('Bakso Urat'), findsOneWidget);
    expect(find.text('Kopi Susu'), findsNothing);

    await tester.enterText(find.byType(EditableText), 'zzz');
    await tester.pumpAndSettle();
    expect(find.text('Tidak ditemukan'), findsOneWidget);
    await tester.enterText(find.byType(EditableText), 'kopi');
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

  testWidgets('each section of Makanan loads by itself, under a top that '
      'already works', (tester) async {
    await setGoldenSurface(tester);
    final partners = _SlowPartners();
    final phone = Completer<Location?>();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProvider.overrideWithValue(null),
          orderRepoProvider.overrideWithValue(_Orders()),
          productRepoProvider.overrideWithValue(_Products()),
          partnerRepoProvider.overrideWithValue(partners),
          myLocationProvider.overrideWith((_) => phone.future),
        ],
        child: goldenApp(const OrderingFlowScreen(initialType: 'food')),
      ),
    );
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.byType(MCircleBack), findsOneWidget);
    expect(find.text('Rekomendasi makanan'), findsOneWidget);
    expect(find.text('Rekomendasi warung'), findsOneWidget);
    expect(find.byType(LoadingTabs), findsOneWidget);
    expect(find.byType(LoadingDishes), findsOneWidget);
    expect(find.byType(LoadingShops), findsOneWidget);
    expect(find.byType(EmptyPlate), findsNothing);

    // The phone tells nothing, long before the shops are here.
    expect(find.text('Mencari lokasimu...'), findsOneWidget);
    phone.complete(null);
    await tester.pump();
    await tester.pump();
    expect(find.text('Mencari lokasimu...'), findsNothing);
    expect(find.text('Pilih lokasi pengantaran'), findsOneWidget);

    // What is typed meanwhile is searched as soon as they are.
    await tester.enterText(find.byType(EditableText), 'kopi');
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(LoadingDishes), findsNothing);
    expect(find.text('Tidak ditemukan'), findsNothing);
    partners.answer.complete(await _Partners().readPartnersForHome());
    await tester.pumpAndSettle();
    expect(find.byType(LoadingShops), findsNothing);
    expect(find.widgetWithText(FoundMenu, 'Kopi Susu'), findsOneWidget);
  });

  testWidgets('a failed load keeps the way back, and tries again; the loading '
      'holds still without animations', (tester) async {
    await setGoldenSurface(tester);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    var partners = _SlowPartners();
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          currentUserProvider.overrideWithValue(null),
          orderRepoProvider.overrideWithValue(_Orders()),
          productRepoProvider.overrideWithValue(_Products()),
          partnerRepoProvider.overrideWith((_) => partners),
        ],
        child: goldenApp(const OrderingFlowScreen(initialType: 'food')),
      ),
    );
    // It would never settle with one of them still moving.
    await tester.pumpAndSettle();
    expect(find.byType(LoadingShops), findsOneWidget);

    partners.answer.completeError(Exception('offline'));
    await tester.pumpAndSettle();
    expect(find.text('Gagal memuat merchant'), findsOneWidget);
    expect(find.byType(MCircleBack), findsOneWidget);

    partners = _SlowPartners();
    ProviderScope.containerOf(
      tester.element(find.byType(StepMerchantList)),
    ).invalidate(partnerRepoProvider);
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.byType(LoadingShops), findsOneWidget);
    partners.answer.complete(await _Partners().readPartnersForHome());
    await tester.pumpAndSettle();
    expect(find.widgetWithText(OutletRow, 'Warung Budi'), findsOneWidget);
  });

  testWidgets('Laundry loads its shops, with no dishes above them', (
    tester,
  ) async {
    await setGoldenSurface(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProvider.overrideWithValue(null),
          orderRepoProvider.overrideWithValue(_Orders()),
          productRepoProvider.overrideWithValue(_Products()),
          partnerRepoProvider.overrideWithValue(_SlowPartners()),
          myLocationProvider.overrideWith((_) async => null),
        ],
        child: goldenApp(const OrderingFlowScreen(initialType: 'laundry')),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Laundry'), findsOneWidget);
    expect(find.byType(LoadingShops), findsOneWidget);
    expect(find.byType(LoadingDishes), findsNothing);
    expect(find.text('Rekomendasi warung'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the cards still fit with large text', (tester) async {
    await setGoldenSurface(tester);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProvider.overrideWithValue(null),
          orderRepoProvider.overrideWithValue(_Orders()),
          productRepoProvider.overrideWithValue(_Products()),
          partnerRepoProvider.overrideWithValue(_Partners()),
          myLocationProvider.overrideWith((_) async => null),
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
          currentUserProvider.overrideWithValue(null),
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
            currentUserProvider.overrideWithValue(null),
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

  testWidgets('Makanan delivers to where the phone is, until another place is '
      'picked', (tester) async {
    await setGoldenSurface(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProvider.overrideWithValue(null),
          orderRepoProvider.overrideWithValue(_Orders()),
          productRepoProvider.overrideWithValue(_Products()),
          partnerRepoProvider.overrideWithValue(_Partners()),
          appRepoProvider.overrideWithValue(_App()),
          myLocationProvider.overrideWith(
            (_) async =>
                const Location(latitude: 1.475, longitude: 124.84, place: ''),
          ),
        ],
        child: goldenApp(const OrderingFlowScreen(initialType: 'food')),
      ),
    );
    await tester.pumpAndSettle();
    final row = find.byType(DeliveryLocationRow);
    // The phone's maps service is not there in a test, so the address is the point.
    expect(
      find.descendant(of: row, matching: find.text('1.4750, 124.8400')),
      findsOneWidget,
    );
    expect(find.widgetWithText(OutletRow, '500 m'), findsOneWidget);

    final container = ProviderScope.containerOf(tester.element(row));
    final location = container.read(deliveryLocationProvider.notifier)
      ..pick(const Location(latitude: 1.5, longitude: 124.84, place: 'Kantor'));
    // The phone answers late: the picked place stays.
    await location.startAt(
      const Location(latitude: 1.475, longitude: 124.84, place: ''),
    );
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: row, matching: find.text('Kantor')),
      findsOneWidget,
    );
    // The distances are from there too.
    expect(find.widgetWithText(OutletRow, '500 m'), findsNothing);

    // Ringkasan opens with the same place, and a pick there comes back here.
    final summary = container.listen(orderSummaryProvider, (_, _) {});
    await tester.pumpAndSettle();
    expect(summary.read().value!.deliveryLocation!.place, 'Kantor');
    location.pick(
      const Location(latitude: 1.48, longitude: 124.84, place: 'Rumah'),
    );
    await tester.pumpAndSettle();
    expect(summary.read().value!.deliveryLocation!.place, 'Rumah');
    expect(
      find.descendant(of: row, matching: find.text('Rumah')),
      findsOneWidget,
    );
  });
}
