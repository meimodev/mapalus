import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_partner/app/modules/modules.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'app_router.g.dart';

// ── Router notifier ───────────────────────────────────────────────────────────

/// Bridges who is signed in and their mode → GoRouter's [refreshListenable].
class _RouterNotifier extends ChangeNotifier {
  _RouterNotifier(this._ref) {
    _ref.listen(currentUserProvider, (_, _) => notifyListeners());
    _ref.listen(partnerModeProvider, (_, _) => notifyListeners());
  }

  final Ref _ref;

  String? redirect(BuildContext context, GoRouterState routerState) {
    final location = routerState.matchedLocation;
    final isOnSigning = location == '/signing';
    final isOnModeGate = location == '/mode-gate';

    if (_ref.read(currentUserProvider) == null) {
      return isOnSigning ? null : '/signing';
    }
    if (_ref.read(partnerModeProvider) == null) {
      // The orders of a shop do not wait for the choice.
      return isOnModeGate || location == orderAlarmPath ? null : '/mode-gate';
    }
    return isOnSigning || isOnModeGate ? '/' : null;
  }
}

// ── Router provider ───────────────────────────────────────────────────────────

@riverpod
GoRouter appRouter(Ref ref) {
  final notifier = _RouterNotifier(ref);

  return GoRouter(
    initialLocation: '/',
    refreshListenable: notifier,
    redirect: notifier.redirect,
    routes: [
      GoRoute(
        path: '/',
        name: 'home',
        // Driver mode gets its own dashboard; merchants get the bottom-nav home.
        builder: (_, _) => Consumer(
          builder: (context, ref, _) {
            final mode = ref.watch(partnerModeProvider);
            switch (mode) {
              case PartnerMode.driver:
                return const DriverDashboardScreen();
              case PartnerMode.kurir:
                return const KurirDashboardScreen();
              case PartnerMode.foodGroceries:
              case PartnerMode.laundry:
                return const HomeScreen();
              case null: // for a frame, until the redirect above
                return Scaffold(backgroundColor: context.colors.canvas);
            }
          },
        ),
      ),
      GoRoute(
        path: '/driver-trip',
        name: 'driver-trip',
        builder: (_, _) => const DriverActiveScreen(),
      ),
      GoRoute(
        path: '/kurir-onboarding',
        name: 'kurir-onboarding',
        builder: (_, _) => const KurirOnboardingScreen(),
      ),
      GoRoute(
        path: orderAlarmPath,
        builder: (_, state) => OrderAlarmScreen(
          key: state.pageKey,
          data: state.extra as Map<String, dynamic>,
        ),
      ),
      GoRoute(
        path: '/order-detail',
        name: 'order-detail',
        builder: (_, state) =>
            OrderDetailScreen(orderId: state.extra as String),
      ),
      GoRoute(
        path: '/balance',
        name: 'balance',
        builder: (_, _) => const BalanceScreen(),
      ),
      GoRoute(
        path: '/signing',
        name: 'signing',
        builder: (_, _) => const SignInScreen(
          title: 'Mapalus Partner',
          icon: Icons.storefront_rounded,
        ),
      ),
      GoRoute(
        path: '/mode-gate',
        name: 'mode-gate',
        builder: (_, _) => const PartnerModeGateScreen(),
      ),
      GoRoute(
        path: '/settings',
        name: 'settings',
        builder: (_, _) => const SettingsScreen(),
      ),
      GoRoute(
        path: '/shop-profile',
        name: 'shop-profile',
        builder: (_, _) => const ShopProfileScreen(),
      ),
      GoRoute(
        path: '/shop-hours',
        name: 'shop-hours',
        builder: (_, _) => const ShopHoursScreen(),
      ),
      GoRoute(
        path: '/product-detail',
        name: 'product-detail',
        builder: (_, state) =>
            ProductDetailScreen(productId: state.extra as String?),
      ),
    ],
  );
}
