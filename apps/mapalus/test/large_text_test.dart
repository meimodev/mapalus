import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapalus/app/modules/account_settings/account_settings_state.dart';
import 'package:mapalus/app/modules/modules.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_flutter_commons/testing.dart';

import 'golden/golden_harness.dart';

final _now = DateTime(2026, 1, 1, 9);
const _maria = UserApp(
  id: 'maria',
  name: 'Maria Magdalena Wowiling',
  phone: '+6281212341234',
  email: 'maria.magdalena.wowiling@example.com',
);

OrderApp _order(OrderStatus status) => OrderApp(
  id: status.name,
  partnerId: 'warung',
  partnerName: 'Rumah Makan Tinutuan Wakeke',
  products: [
    for (final (name, price) in [
      ('Nasi Kuning Cakalang Suwir', 28000.0),
      ('Klappertaart Panggang Kenari', 122000.0),
    ])
      ProductOrder(
        product: Product(
          id: name,
          partnerId: 'warung',
          name: name,
          price: price,
        ),
        quantity: 2,
        totalPrice: price * 2,
      ),
  ],
  status: status,
  lastUpdate: _now,
  createdAt: _now,
  totalAmount: 1306500,
  deliveryFee: 12500,
  note: 'Tolong jangan pedas, dan bungkus terpisah',
  driverId: 'kurir',
  driverName: 'Stevanus Lumentut',
  driverPhone: '+62813',
  orderBy: _maria,
  payment: Payment(
    id: 'bayar',
    orderId: status.name,
    method: PaymentMethod.cash,
    status: PaymentStatus.placed,
    lastUpdate: _now,
    amount: 1306500,
    createdAt: _now,
  ),
  delivery: OrderDelivery(
    id: 'antar',
    orderId: status.name,
    weight: 1,
    price: 12500,
    distance: 1,
    status: DeliveryStatus.values.first,
    selectedTime: DeliveryTime(
      id: 'pagi',
      available: true,
      discount: 0,
      name: DeliveryTimeName.morning,
      start: _now,
      end: _now,
    ),
    selectedDate: _now,
    lastUpdate: _now,
    destination: const Location(
      latitude: 1.48,
      longitude: 124.85,
      place: 'Jalan Sam Ratulangi, Wenang Utara',
      detail: 'Pagar biru di sebelah gereja',
    ),
  ),
);

class _OrderList extends OrdersNotifier {
  @override
  OrdersState build() => OrdersState(
    orders: [_order(OrderStatus.placed), _order(OrderStatus.inTransit)],
  );
}

class _Orders extends Fake implements OrderRepo {
  @override
  Stream<OrderApp> readOrderDetailStream(String orderId) =>
      const Stream.empty();
}

class _Addresses extends Fake implements AddressRepo {
  @override
  Future<List<SavedAddress>> listForUser(String userId) async => const [
    SavedAddress(
      id: 'rumah',
      label: 'Rumah orang tua di Tomohon',
      address: 'Jalan Sam Ratulangi, Wenang Utara',
      detail: 'Pagar biru di sebelah gereja',
      isPrimary: true,
    ),
  ];
}

class _Vouchers extends Fake implements VoucherRepo {
  @override
  Future<List<Voucher>> listMine() async => [
    Voucher(id: 'v', code: 'MAPALUSHEMAT10', discount: 0.1, expiresAt: _now),
  ];
}

class _Notifications extends Fake implements NotificationRepo {
  @override
  Stream<bool> streamHasUnread(String userId) => Stream.value(true);
  @override
  Stream<List<UserNotification>> streamNotifications(
    String userId, {
    required int limit,
  }) => Stream.value([
    UserNotification(
      id: 'n',
      title: 'Pesanan sedang diantar oleh kurir',
      body: 'Stevanus Lumentut sedang menuju lokasi pengantaran kamu.',
      timestamp: _now,
    ),
  ]);
}

class _Account extends AccountSettingsNotifier {
  @override
  Future<AccountSettingsState> build() async =>
      const AccountSettingsState(currentVersion: '2.0.3');
}

class _SignedIn extends CurrentSession {
  @override
  Session build() => const Session(
    SessionStatus.signedIn,
    user: _maria,
    account: AuthAccount(uid: 'maria', phone: '+6281212341234'),
  );
}

class _Guest extends CurrentSession {
  @override
  Session build() => const Session(SessionStatus.guest);
}

class _Auth extends Fake implements AuthRepo {
  @override
  Duration get codeWait => Duration.zero;
}

class _Users extends Fake implements UserRepo {
  _Users(this.session);
  @override
  final Session session;
  @override
  Stream<Session> get sessionStream => const Stream.empty();
}

/// Shows [screen] with the fakes above and the app's own fonts.
Future<void> pumpScreen(
  WidgetTester tester,
  Widget screen,
  CurrentSession Function() session,
) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentSessionProvider.overrideWith(session),
        authRepoProvider.overrideWithValue(_Auth()),
        userRepoProvider.overrideWithValue(
          _Users(const Session(SessionStatus.guest)),
        ),
        accountSettingsProvider.overrideWith(_Account.new),
        currentThemeModeProvider.overrideWithBuild((_, _) => ThemeMode.system),
        ordersProvider.overrideWith(_OrderList.new),
        orderRepoProvider.overrideWithValue(_Orders()),
        addressRepoProvider.overrideWithValue(_Addresses()),
        voucherRepoProvider.overrideWithValue(_Vouchers()),
        notificationRepoProvider.overrideWithValue(_Notifications()),
      ],
      child: goldenApp(screen),
    ),
  );
  // Measures the real letters, not the test font.
  await loadGoldenFonts(tester);
}

/// Each screen with the largest text that `main.dart` allows. The ordering steps have their own
/// tests, with larger text still.
void main() {
  useOfflineHttp();

  final guest = <String, Widget>{
    'onboarding': const OnboardingScreen(),
    'signing': const SigningScreen(),
    'home, guest': const HomeScreen(),
    'profile, guest': const AccountSettingsScreen(),
  };
  final signedIn = <String, Widget>{
    'home': const MainHomeScreen(),
    'orders': const OrdersScreen(),
    'order, placed': OrderDetailScreen(order: _order(OrderStatus.placed)),
    'order, on its way': OrderDetailScreen(
      order: _order(OrderStatus.inTransit),
    ),
    'order, delivered': OrderDetailScreen(order: _order(OrderStatus.delivered)),
    'rating': OrderRatingScreen(order: _order(OrderStatus.delivered)),
    'profile': const AccountSettingsScreen(),
    'edit profile': const EditProfilScreen(),
    'addresses': const AlamatTersimpanScreen(),
    'payment': const MetodePembayaranScreen(),
    'vouchers': const VoucherSayaScreen(),
    'notification settings': const NotifikasiPengaturanScreen(),
    'settings': const PengaturanScreen(),
    'notifications': const NotificationScreen(),
  };

  for (final (screens, session) in [
    (guest, _Guest.new),
    (signedIn, _SignedIn.new),
  ]) {
    for (final MapEntry(key: name, value: screen) in screens.entries) {
      for (final size in const [Size(360, 800), Size(320, 568)]) {
        testWidgets('$name fits large text, ${size.width.toInt()} wide', (
          tester,
        ) async {
          await setGoldenSurface(tester, surfaceSize: size);
          tester.platformDispatcher.textScaleFactorTestValue = 1.3;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          await pumpScreen(tester, screen, session);
          expect(tester.takeException(), isNull);

          // Lists build what is below only once it is scrolled to.
          final list = find.byWidgetPredicate(
            (widget) => widget is Scrollable && widget.axis == Axis.vertical,
          );
          if (list.evaluate().isNotEmpty) {
            await tester.drag(list.first, const Offset(0, -3000));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
          }
        });
      }
    }
  }

  testWidgets('order detail as an image', (tester) async {
    await setGoldenSurface(tester);
    await pumpScreen(
      tester,
      OrderDetailScreen(order: _order(OrderStatus.inTransit)),
      _SignedIn.new,
    );
    await expectGoldens(
      tester,
      find.byType(OrderDetailScreen),
      'golden/goldens/order_detail_screen',
    );
  });
}
