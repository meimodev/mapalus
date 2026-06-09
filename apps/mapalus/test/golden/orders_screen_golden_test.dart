import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapalus/app/modules/modules.dart';

import 'golden_harness.dart';

void main() {
  useOfflineHttp();

  testWidgets('orders hub — Aktif/Riwayat', (tester) async {
    await setGoldenSurface(tester);

    // ordersProvider builds synchronously from dummyOrders — no override needed.
    await tester.pumpWidget(
      ProviderScope(child: goldenApp(const OrdersScreen())),
    );
    await loadGoldenFonts(tester);

    await expectLater(
      find.byType(OrdersScreen),
      matchesGoldenFile('goldens/orders_screen.png'),
    );
  });
}
