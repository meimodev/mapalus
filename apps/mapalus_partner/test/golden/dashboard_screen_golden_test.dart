import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapalus_flutter_commons/testing.dart';
import 'package:mapalus_partner/app/modules/home/dashboard/dashboard_controller.dart';
import 'package:mapalus_partner/app/modules/home/dashboard/dashboard_screen.dart';
import 'package:mapalus_partner/app/modules/home/dashboard/dashboard_state.dart';
import 'package:mapalus_partner/app/modules/home/orders/orders_controller.dart';
import 'package:mapalus_partner/app/modules/home/orders/orders_state.dart';

import 'golden_harness.dart';

/// Stand-in for the Supabase-backed dashboard notifier: fixed stats, no
/// partner profile — renders header + stat cards + queue tabs deterministically.
class _FakeDashboardNotifier extends DashboardNotifier {
  @override
  Future<DashboardData> build() async => const DashboardData(
    partner: null,
    totalOrders: 8,
    completedOrders: 5,
    pendingOrders: 3,
    revenue: 250000,
  );
}

/// Empty, settled order queue → "Belum ada pesanan" under the tabs.
class _FakeOrdersNotifier extends OrdersNotifier {
  @override
  OrdersState build() => const OrdersState(isLoading: false);
}

void main() {
  useOfflineHttp();

  testWidgets('merchant dashboard — stats + empty queue', (tester) async {
    await setGoldenSurface(tester);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dashboardProvider.overrideWith(_FakeDashboardNotifier.new),
          ordersProvider.overrideWith(_FakeOrdersNotifier.new),
        ],
        child: goldenApp(const DashboardScreen()),
      ),
    );
    await loadGoldenFonts(tester, settle: false);

    await expectGoldens(
      tester,
      find.byType(DashboardScreen),
      'goldens/dashboard_screen',
    );
  });
}
