import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapalus/app/modules/modules.dart';

import 'golden_harness.dart';

void main() {
  useOfflineHttp();

  testWidgets('orders hub — Aktif/Riwayat', (tester) async {
    await setGoldenSurface(tester);

    // ordersProvider builds synchronously from dummyOrders — no override needed.
    // Pin the clock: order timestamps come from `clock.now()` in the controller,
    // which builds lazily on first read during pumpWidget. Without this the card
    // time labels (e.g. "Tue, 09 Jun 02:48") drift and rot the golden daily.
    await withClock(Clock.fixed(DateTime(2026, 1, 1, 9)), () async {
      await tester.pumpWidget(
        ProviderScope(child: goldenApp(const OrdersScreen())),
      );
      await loadGoldenFonts(tester);

      await expectLater(
        find.byType(OrdersScreen),
        matchesGoldenFile('goldens/orders_screen.png'),
      );
    });
  });
}
