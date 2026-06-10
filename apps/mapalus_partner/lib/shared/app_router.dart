import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapalus_partner/app/modules/modules.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'app_router.g.dart';

// ── Router notifier ───────────────────────────────────────────────────────────

/// Bridges [PartnerAuthNotifier] → GoRouter's [refreshListenable].
class _RouterNotifier extends ChangeNotifier {
  _RouterNotifier(this._ref) {
    _ref.listen(partnerAuthProvider, (_, _) => notifyListeners());
    _ref.listen(partnerModeProvider, (_, _) => notifyListeners());
  }

  final Ref _ref;

  String? redirect(BuildContext context, GoRouterState routerState) {
    final authStatus = _ref.read(partnerAuthProvider);
    final mode = _ref.read(partnerModeProvider);
    final location = routerState.matchedLocation;
    final isOnSigning = location == '/signing';
    final isOnModeGate = location == '/mode-gate';

    switch (authStatus) {
      case PartnerAuthStatus.loading:
        return null;
      case PartnerAuthStatus.unauthenticated:
        return isOnSigning ? null : '/signing';
      case PartnerAuthStatus.authenticated:
        if (mode == null) {
          return isOnModeGate ? null : '/mode-gate';
        }
        if (isOnSigning || isOnModeGate) return '/';
        return null;
    }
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
          builder: (_, ref, _) {
            final mode = ref.watch(partnerModeProvider);
            switch (mode) {
              case PartnerMode.driver:
                return const DriverDashboardScreen();
              case PartnerMode.kurir:
                return const KurirDashboardScreen();
              case PartnerMode.foodGroceries:
              case PartnerMode.laundry:
              case null:
                return const HomeScreen();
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
        path: '/admin/drivers',
        name: 'admin-drivers',
        // Client-side admin gate (allowlist). Non-admins are bounced home.
        redirect: (_, _) => isCurrentAccountAdmin() ? null : '/',
        builder: (_, _) => const DriverApprovalScreen(),
      ),
      GoRoute(
        path: '/order-detail',
        name: 'order-detail',
        builder: (_, state) =>
            OrderDetailScreen(orderId: state.extra as String),
      ),
      GoRoute(
        path: '/signing',
        name: 'signing',
        builder: (_, _) => const SigningScreen(),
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
        path: '/product-detail',
        name: 'product-detail',
        builder: (_, state) =>
            ProductDetailScreen(productId: state.extra as String?),
      ),
    ],
  );
}
