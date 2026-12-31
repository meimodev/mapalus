import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapalus/app/modules/modules.dart';
import 'package:mapalus/app/modules/ordering_flow/widgets/widgets.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_flutter_commons/testing.dart';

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
  Product _product(
    String shop,
    ProductType type,
    String name,
    double price, [
    int stock = 0,
  ]) => Product(
    id: '$shop-$name',
    partnerId: shop,
    type: type,
    name: name,
    price: price,
    weight: 1000,
    stockCount: stock,
    status: ProductStatus.available,
  );

  @override
  Future<List<Product>> readProducts(GetProductRequest req) async => [
    _product('warung', ProductType.food, 'Tinutuan', 18000, 2),
    _product('warung', ProductType.food, 'Sudah habis', 9000),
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

class _Addresses extends Fake implements AddressRepo {
  final saved = <SavedAddress>[];

  @override
  Future<List<SavedAddress>> listForUser(String userId) async => const [
    SavedAddress(id: 'k', label: 'Kantor', address: 'Jl. Boulevard 2'),
    SavedAddress(
      id: 'r',
      label: 'Rumah',
      address: 'Jl. Sam Ratulangi 1',
      detail: 'Pagar biru',
      isPrimary: true,
      lat: 1.48,
      lng: 124.85,
    ),
  ];
  @override
  Future<SavedAddress> save(SavedAddress address) async {
    saved.add(address);
    return address;
  }
}

class _App extends Fake implements AppRepo {
  _App({this.hour = 12, this.slots});
  final int hour;
  final List<DeliveryTime>? slots;

  @override
  Future<DeliveryModifiers?> getDeliveryModifiers() async =>
      DeliveryModifiers.fromJson({
        'distance_price': 2000,
        'distance_unit': 1,
        'weight_price': 1000,
        'weight_unit': 1000,
      });
  @override
  Future<BalanceSettings> getBalanceSettings() async =>
      const BalanceSettings(active: true, serviceFee: 3000);
  @override
  Future<List<DeliveryTime>> getDeliveryTimes() async =>
      slots ??
      DeliveryTimeConfig.fallback().toDeliveryTimes(
        DateTime.now().copyWith(hour: hour),
      );
}

class _Vouchers extends Fake implements VoucherRepo {
  static const _all = [
    Voucher(id: 'a', code: 'BESAR', discount: 0.5, minimumOrder: 40000),
    Voucher(id: 'b', code: 'KECIL', discount: 0.05),
    Voucher(id: 'c', code: 'HEMAT5', discount: 0.1),
  ];
  @override
  Future<Voucher?> redeem(String code) async =>
      _all.where((v) => v.code == code).firstOrNull;
  @override
  Future<List<Voucher>> listMine() async => [
    for (final v in _all)
      if (v.code != used) v,
  ];
  String? used;
}

class _SignedIn extends CurrentSession {
  _SignedIn({
    this.phone = '+62812',
    this.verified = true,
    this.preferredPaymentMethod,
  });

  /// Empty for a Google login that did not confirm the number of its SIM.
  final String phone;
  final bool verified;
  final String? preferredPaymentMethod;

  @override
  Session build() => Session(
    SessionStatus.signedIn,
    user: UserApp(
      id: 'budi',
      name: 'Budi',
      phone: phone,
      preferredPaymentMethod: preferredPaymentMethod,
    ),
    account: AuthAccount(uid: 'budi', phone: verified ? phone : ''),
  );
}

/// A Google login; its phone number was verified on another phone.
class _Auth extends Fake implements AuthRepo {
  @override
  AuthAccount? account = const AuthAccount(uid: 'budi');
  @override
  Duration get codeWait => Duration.zero;
  @override
  Future<void> refreshAccount() async =>
      account = const AuthAccount(uid: 'budi', phone: '+628123456789');
}

class _Users extends Fake implements UserRepo {
  @override
  Future<void> reload() async {}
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
            currentSessionProvider.overrideWith(_SignedIn.new),
            orderRepoProvider.overrideWithValue(orders),
            productRepoProvider.overrideWithValue(_Products()),
            partnerRepoProvider.overrideWithValue(_Partners()),
            appRepoProvider.overrideWithValue(_App()),
            addressRepoProvider.overrideWithValue(_Addresses()),
          ],
          child: goldenApp(const OrderingFlowScreen(initialType: 'laundry')),
        ),
      );
      await tester.pumpAndSettle();

      final container = ProviderScope.containerOf(
        tester.element(find.byType(OrderingFlowScreen)),
      );
      container
          .read(cartProvider.notifier)
          .addOrUpdateProduct(
            ProductOrder(
              product: _Products()._product(
                'warung',
                ProductType.food,
                'Mie',
                1,
              ),
              quantity: 1,
              totalPrice: 1,
            ),
          );

      expect(find.text('Toko warung'), findsNothing);
      await tester.tap(find.text('Toko kilat'));
      await tester.pumpAndSettle();
      expect(find.text('Cuci kering'), findsNothing);
      await tester.tap(find.text('Express'));
      await tester.enterText(find.byType(TextField), '2,5');
      await tester.tap(find.text('Lanjut ke penjemputan'));
      await tester.pumpAndSettle();
      expect(find.textContaining('pesanan dari Toko warung'), findsOneWidget);
      await tester.tap(find.text('Ganti keranjang'));
      await tester.pumpAndSettle();

      // The map and the slot sheet need a device, so choose behind them.
      final summary = container.read(orderSummaryProvider.notifier);
      final slots = container.read(orderSummaryProvider).value!.deliveryTimes;
      container
          .read(deliveryLocationProvider.notifier)
          .pick(
            const Location(latitude: 1.48, longitude: 124.85, place: 'Rumah'),
          );
      summary.onSelectedDeliveryTime(slots.last, 'nanti');
      summary.onSelectedPayment(PaymentMethod.cash, 'Tunai');
      await tester.pump();

      orders.answers.addAll([
        const AppException('price_changed', detail: '61000'),
        const AppException('network'),
      ]);
      expect(find.text('Biaya layanan'), findsOneWidget);
      await tester.tap(find.text('Pesan sekarang'));
      await tester.pumpAndSettle();
      expect(orders.sent.single.serviceFee, 3000);
      expect(
        orders.sent.single.totalAmount,
        50000 + orders.sent.single.deliveryFee + 3000,
      );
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

        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await tester.pumpAndSettle();
        expect(find.text('Lihat pesanan saya').hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
        return;
      }
      orders.answers.add(orders.sent.last.copyWith(number: 656231));
      await tester.tap(find.text('Coba lagi'));
      await tester.pumpAndSettle();
      expect(find.text('Pesanan berhasil dibuat!'), findsOneWidget);
      expect(find.text('Menunggu konfirmasi dari Toko kilat.'), findsOneWidget);
      expect(find.text('#656231'), findsOneWidget);
      expect(find.text('Express'), findsOneWidget);
      expect({for (final order in orders.sent) order.id}, hasLength(1));
      expect(orders.basket, isEmpty);
    });
  }

  for (final (hour, atFirst) in [
    (12, 'Pesan sekarang'),
    (22, 'Pilih waktu dulu'),
  ]) {
    testWidgets('checkout at $hour:00 says what is still missing', (
      tester,
    ) async {
      await setGoldenSurface(tester);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentUserProvider.overrideWithValue(null),
            partnerRepoProvider.overrideWithValue(_Partners()),
            appRepoProvider.overrideWithValue(_App(hour: hour)),
            orderRepoProvider.overrideWithValue(_Orders()),
          ],
          child: goldenApp(
            Scaffold(
              body: StepOrderSummary(onNext: () {}, onBack: () {}),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Pilih lokasi dulu'), findsOneWidget);

      ProviderScope.containerOf(tester.element(find.byType(StepOrderSummary)))
          .read(deliveryLocationProvider.notifier)
          .pick(
            const Location(latitude: 1.48, longitude: 124.85, place: 'Rumah'),
          );
      await tester.pumpAndSettle();
      expect(find.text(atFirst), findsOneWidget);
      if (hour == 22) return;

      await tester.tap(find.text('Antar nanti'));
      await tester.pumpAndSettle();
      expect(find.text('Pilih waktu dulu'), findsOneWidget);
      await tester.tap(find.text('Antar sekarang'));
      await tester.pumpAndSettle();
      expect(find.text('Pesan sekarang'), findsOneWidget);
    });
  }

  testWidgets('checkout at a closed shop offers only slots after it opens', (
    tester,
  ) async {
    await setGoldenSurface(tester);
    final now = DateTime.now();
    final partners = _Partners();
    partners.shops[0] = partners.shops[0].copyWith(
      openOverride: false,
      overrideUntil: now.add(const Duration(hours: 30)),
    );
    // Whatever the time of the test, the first two end before the shop opens and the last one after.
    final slots = [
      for (final (name, hours) in [
        (DeliveryTimeName.now, 0),
        (DeliveryTimeName.morning, 0),
        (DeliveryTimeName.noon, 60),
      ])
        DeliveryTime(
          id: name.name,
          name: name,
          available: true,
          discount: 0,
          start: now,
          end: now.add(Duration(hours: hours)),
        ),
    ];
    final container = ProviderContainer(
      overrides: [
        currentUserProvider.overrideWithValue(null),
        partnerRepoProvider.overrideWithValue(partners),
        appRepoProvider.overrideWithValue(_App(slots: slots)),
        orderRepoProvider.overrideWithValue(_Orders()),
      ],
    );
    addTearDown(container.dispose);
    container.listen(cartProvider, (_, _) {});
    container
        .read(cartProvider.notifier)
        .addOrUpdateProduct(
          ProductOrder(
            product: _Products()._product(
              'warung',
              ProductType.food,
              'Tinutuan',
              18000,
              5,
            ),
            quantity: 1,
            totalPrice: 18000,
          ),
        );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: goldenApp(
          Scaffold(
            body: StepOrderSummary(onNext: () {}, onBack: () {}),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    DeliveryTime? chosen() =>
        container.read(orderSummaryProvider).value!.deliveryTime;

    // It starts at "Antar nanti", because the shop cannot deliver now.
    expect(chosen(), isNull);
    await tester.tap(find.text('Pagi'));
    expect(chosen(), isNull);
    await tester.tap(find.text('Siang'));
    expect(chosen()!.name, DeliveryTimeName.noon);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Antar sekarang'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Tutup · buka '), findsOneWidget);
    expect(chosen(), isNull);
  });

  testWidgets('checkout fits large text, and offers the vouchers that work', (
    tester,
  ) async {
    await setGoldenSurface(tester, surfaceSize: const Size(360, 1600));
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProvider.overrideWithValue(
            const UserApp(id: 'budi', name: 'Budi', phone: '+62812'),
          ),
          addressRepoProvider.overrideWithValue(_Addresses()),
          partnerRepoProvider.overrideWithValue(_Partners()),
          appRepoProvider.overrideWithValue(_App()),
          orderRepoProvider.overrideWithValue(_Orders()),
          voucherRepoProvider.overrideWithValue(_Vouchers()),
        ],
        child: goldenApp(
          Scaffold(
            body: StepOrderSummary(onNext: () {}, onBack: () {}),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(StepOrderSummary)),
    );
    container
        .read(cartProvider.notifier)
        .addOrUpdateProduct(
          ProductOrder(
            product: _Products()._product(
              'warung',
              ProductType.food,
              'Tinutuan',
              18000,
              5,
            ),
            quantity: 2,
            totalPrice: 36000,
          ),
        );

    await tester.tap(find.text('Antar nanti'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Siang'));
    await tester.tap(find.text('Siang'));
    await tester.pumpAndSettle();
    expect(
      container.read(orderSummaryProvider).value!.deliveryTime!.name,
      DeliveryTimeName.noon,
    );

    container.listen(userVouchersProvider('budi'), (_, _) {});
    await tester.ensureVisible(find.text('Pilih voucher'));
    await tester.tap(find.text('Pilih voucher'));
    await tester.pumpAndSettle();
    // The largest saving first; what this basket is too small for comes last.
    final offers = ['HEMAT5', 'KECIL', 'BESAR\nBelanja Rp. 4.000 lagi'];
    final tops = [for (final o in offers) tester.getTopLeft(find.text(o)).dy];
    expect(tops, [...tops]..sort());
    expect(find.text('-Rp. 1.800'), findsOneWidget);
    await tester.tap(find.text(offers.last));
    await tester.pumpAndSettle();
    expect(container.read(cartProvider).voucher, isNull);

    for (final (code, problem) in [
      ('SALAH', 'Kode voucher tidak valid'),
      ('BESAR', 'Minimal belanja Rp. 40.000'),
    ]) {
      await tester.enterText(find.byType(TextField), code);
      await tester.tap(find.text('Pasang'));
      await tester.pumpAndSettle();
      expect(find.text(problem).hitTestable(), findsOneWidget);
    }
    await tester.enterText(find.byType(TextField), '');

    await tester.tap(find.text('HEMAT5'));
    await tester.pumpAndSettle();
    expect(find.text('Pasang'), findsNothing);
    expect(find.text('HEMAT5'), findsOneWidget);
    expect(find.text('-Rp. 3.600'), findsNWidgets(2)); // its row, and the bill

    await tester.tap(find.text('Lepas'));
    await tester.pumpAndSettle();

    // Used on another order since: no longer offered, though Profil still holds the old list.
    (container.read(voucherRepoProvider) as _Vouchers).used = 'HEMAT5';
    await tester.tap(find.text('Pilih voucher'));
    await tester.pumpAndSettle();
    expect(find.text('KECIL'), findsOneWidget);
    expect(find.text('HEMAT5'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('food: the product note and a saved address go with the order', (
    tester,
  ) async {
    await setGoldenSurface(tester);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform_views,
      (_) async => 1,
    );
    final orders = _Orders();
    final addresses = _Addresses();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentSessionProvider.overrideWith(
            // Saved when transfer could still be chosen.
            () => _SignedIn(preferredPaymentMethod: 'transfer'),
          ),
          orderRepoProvider.overrideWithValue(orders),
          productRepoProvider.overrideWithValue(_Products()),
          partnerRepoProvider.overrideWithValue(_Partners()),
          myLocationProvider.overrideWith((_) async => null),
          appRepoProvider.overrideWithValue(_App()),
          addressRepoProvider.overrideWithValue(addresses),
          voucherRepoProvider.overrideWithValue(_Vouchers()),
        ],
        child: goldenApp(const OrderingFlowScreen(initialType: 'food')),
      ),
    );
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(OrderingFlowScreen)),
    );
    // Left over from another shop: must not reach this one.
    container.read(cartProvider.notifier)
      ..addOrUpdateProduct(
        ProductOrder(
          product: _Products()._product('lain', ProductType.food, 'Nasi', 1),
          quantity: 1,
          totalPrice: 1,
        ),
      )
      ..onChangedNote('untuk toko lain');

    // On the recommended dish first, then on the shop itself.
    await tester.tap(find.text('Toko warung').last);
    await tester.pumpAndSettle();
    expect(find.text('Sudah habis'), findsNothing);

    // The menu's own + asks before it empties the basket, and "Batal" keeps it.
    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(
      container.read(cartProvider).productOrders.single.product.name,
      'Nasi',
    );
    expect(container.read(cartProvider).note, 'untuk toko lain');

    await tester.tap(find.text('Tinutuan'));
    await tester.pumpAndSettle();
    // Two left, so the third tap does nothing.
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.byIcon(Icons.add_rounded));
      await tester.pump();
    }
    expect(find.textContaining('36.000'), findsOneWidget);
    // The whole price is readable on the button.
    final label = find.textContaining('Tambah ·');
    expect(
      tester.renderObject<RenderParagraph>(label).didExceedMaxLines,
      isFalse,
    );
    final button = tester.getRect(
      find.ancestor(of: label, matching: find.byType(MButton)),
    );
    expect(button.expandToInclude(tester.getRect(label)), button);
    expect(find.text('untuk toko lain'), findsNothing);
    await tester.enterText(find.byType(TextField).last, 'tanpa sambal');
    await tester.tap(find.textContaining('Tambah ·'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ganti keranjang'));
    await tester.pumpAndSettle();
    expect(
      container.read(cartProvider).productOrders.single.product.name,
      'Tinutuan',
    );

    // On the dish's own page, less than one takes it out of the basket and closes the page.
    await tester.tap(find.text('Tinutuan').first);
    await tester.pumpAndSettle();
    final notifier = container.read(cartProvider.notifier);
    await notifier.applyVoucherCode('HEMAT5');
    final minus = find.descendant(
      of: find.byType(ConsumerProductDetailScreen),
      matching: find.byIcon(Icons.remove_rounded),
    );
    await tester.tap(minus);
    await tester.pumpAndSettle();
    expect(container.read(cartProvider).productOrders, hasLength(1));
    final basket = container.read(cartProvider);
    await tester.tap(minus);
    await tester.pumpAndSettle();
    expect(find.byType(ConsumerProductDetailScreen), findsNothing);
    expect(find.text('Tinutuan'), findsOneWidget);
    expect(container.read(cartProvider).productOrders, isEmpty);
    expect(basket.voucher, isNotNull);
    expect(container.read(cartProvider).voucher, isNull);
    expect(orders.basket, isEmpty);
    expect(find.byType(MFloatingCartBar), findsNothing);
    notifier
      ..addOrUpdateProduct(basket.productOrders.single)
      ..onChangedNote(basket.note);
    await tester.pumpAndSettle();

    await tester.tap(find.byType(MFloatingCartBar));
    await tester.pumpAndSettle();
    expect(find.text('tanpa sambal'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pumpAndSettle();
    expect(container.read(cartProvider).productOrders.single.quantity, 2);
    await tester.tap(find.text('Lanjutkan'));
    await tester.pumpAndSettle();
    expect(find.text('Bayar ke kurir'), findsOneWidget);
    expect(find.text('Tunai atau transfer'), findsOneWidget);

    // Back to the basket before choosing a location, and forward again.
    await tester.tap(find.byType(MCircleBack));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lanjutkan'));
    await tester.pumpAndSettle();

    // Without a map point: marked on the map once, then kept.
    await tester.tap(find.text('Pilih lokasi pengantaran'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Belum ada titik peta'), findsOneWidget);
    await tester.tap(find.text('Kantor'));
    await tester.pumpAndSettle();
    Navigator.of(tester.element(find.byType(LocationPickerScreen))).pop(
      const Location(
        latitude: 1.5,
        longitude: 124.9,
        place: '1.5, 124.9',
        detail: 'Lantai 3',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Jl. Boulevard 2'), findsOneWidget);
    expect(
      (addresses.saved.single.lat, addresses.saved.single.lng),
      (1.5, 124.9),
    );
    expect(addresses.saved.single.detail, 'Lantai 3');

    await tester.tap(find.text('Jl. Boulevard 2'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rumah'));
    await tester.pumpAndSettle();
    expect(find.text('Pagar biru'), findsOneWidget); // saved with the address
    expect(find.text('Pengantaran'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);

    // The patokan is changed on the map; the typed address stays while the pin does.
    await tester.tap(find.text('Jl. Sam Ratulangi 1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pilih di peta'));
    await tester.pumpAndSettle();
    expect(find.text('Pagar biru'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Pagar biru, lantai 2 ');
    await tester.tap(find.text('Konfirmasi lokasi'));
    await tester.pumpAndSettle();
    expect(find.text('Pagar biru, lantai 2'), findsOneWidget);
    container
        .read(orderSummaryProvider.notifier)
        .onSelectedDeliveryTime(
          container.read(orderSummaryProvider).value!.deliveryTimes.last,
          'nanti',
        );
    await tester.pump();
    orders.answers.add(const AppException('network'));
    await tester.tap(find.text('Pesan sekarang'));
    await tester.pumpAndSettle();

    final sent = orders.sent.single;
    expect(sent.note, 'tanpa sambal');
    expect(sent.payment.method, PaymentMethod.cash);
    expect(
      sent.delivery!.destination,
      const Location(
        latitude: 1.48,
        longitude: 124.85,
        place: 'Jl. Sam Ratulangi 1',
        detail: 'Pagar biru, lantai 2',
      ),
    );
  });

  testWidgets('a basket from a shop no longer listed still leads back out', (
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
          myLocationProvider.overrideWith((_) async => null),
        ],
        child: goldenApp(const OrderingFlowScreen(initialType: 'food')),
      ),
    );
    await tester.pumpAndSettle();
    ProviderScope.containerOf(tester.element(find.byType(OrderingFlowScreen)))
        .read(cartProvider.notifier)
        .addOrUpdateProduct(
          ProductOrder(
            product: _Products()._product('tutup', ProductType.food, 'Nasi', 1),
            quantity: 1,
            totalPrice: 1,
          ),
        );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(MFloatingCartBar));
    await tester.pumpAndSettle();
    expect(find.byType(StepCartReview), findsOneWidget);
    await tester.tap(find.byType(MCircleBack));
    await tester.pumpAndSettle();
    expect(find.byType(StepProductSelection), findsOneWidget);
    await tester.tap(find.byType(MCircleBack));
    await tester.pumpAndSettle();
    expect(find.byType(StepMerchantList), findsOneWidget);
  });

  testWidgets('a Google login orders once its phone is verified', (
    tester,
  ) async {
    await setGoldenSurface(tester);
    final orders = _Orders()..answers.add(const AppException('network'));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentSessionProvider.overrideWith(() => _SignedIn(phone: '')),
          authRepoProvider.overrideWithValue(_Auth()),
          userRepoProvider.overrideWithValue(_Users()),
          orderRepoProvider.overrideWithValue(orders),
          productRepoProvider.overrideWithValue(_Products()),
          partnerRepoProvider.overrideWithValue(_Partners()),
          appRepoProvider.overrideWithValue(_App()),
          addressRepoProvider.overrideWithValue(_Addresses()),
        ],
        child: goldenApp(const OrderingFlowScreen(initialType: 'laundry')),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Toko kilat'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Express'));
    await tester.enterText(find.byType(TextField), '2');
    await tester.tap(find.text('Lanjut ke penjemputan'));
    await tester.pumpAndSettle();
    ProviderScope.containerOf(tester.element(find.byType(StepOrderSummary)))
        .read(deliveryLocationProvider.notifier)
        .pick(
          const Location(latitude: 1.48, longitude: 124.85, place: 'Rumah'),
        );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Pesan sekarang'));
    await tester.pumpAndSettle();
    expect(find.text('Verifikasi nomor HP'), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(find.text('Verifikasi nomor HP'), findsNothing);
    expect(orders.sent, isEmpty);

    await tester.tap(find.text('Pesan sekarang'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '08123456789');
    await tester.pump();
    await tester.tap(find.text('Kirim kode OTP'));
    await tester.pumpAndSettle();
    expect(orders.sent, hasLength(1));
  });

  testWidgets('a food order as images: list, checkout and result', (
    tester,
  ) async {
    await setGoldenSurface(tester);
    final orders = _Orders();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentSessionProvider.overrideWith(
            // Confirmed at a Google sign-up, so without an SMS code.
            () => _SignedIn(verified: false),
          ),
          orderRepoProvider.overrideWithValue(orders),
          productRepoProvider.overrideWithValue(_Products()),
          partnerRepoProvider.overrideWithValue(_Partners()),
          myLocationProvider.overrideWith((_) async => null),
          appRepoProvider.overrideWithValue(_App()),
          addressRepoProvider.overrideWithValue(_Addresses()),
          voucherRepoProvider.overrideWithValue(_Vouchers()),
        ],
        child: goldenApp(const OrderingFlowScreen(initialType: 'food')),
      ),
    );
    await loadGoldenFonts(tester);
    Future<void> image(String name) => expectGoldens(
      tester,
      find.byType(OrderingFlowScreen),
      'golden/goldens/$name',
    );

    final container = ProviderScope.containerOf(
      tester.element(find.byType(OrderingFlowScreen)),
    );
    container
        .read(cartProvider.notifier)
        .addOrUpdateProduct(
          ProductOrder(
            product: _Products()._product(
              'warung',
              ProductType.food,
              'Tinutuan',
              18000,
              2,
            ),
            quantity: 2,
            totalPrice: 36000,
          ),
        );
    await tester.pumpAndSettle();
    await image('food_list');

    await tester.tap(find.byType(MFloatingCartBar));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lanjutkan'));
    await tester.pumpAndSettle();
    container
        .read(deliveryLocationProvider.notifier)
        .pick(
          const Location(latitude: 1.48, longitude: 124.85, place: 'Rumah'),
        );
    await tester.pumpAndSettle();
    await image('order_summary');

    orders.answers.add(const AppException('network'));
    await tester.tap(find.text('Pesan sekarang'));
    await tester.pumpAndSettle();
    orders.answers.add(orders.sent.last.copyWith(number: 656231));
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    await image('order_result');
  });
}
