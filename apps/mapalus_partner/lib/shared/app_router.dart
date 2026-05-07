import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:mapalus_partner/app/modules/modules.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'app_router.g.dart';

// ── Router notifier ───────────────────────────────────────────────────────────

/// Bridges [PartnerAuthNotifier] → GoRouter's [refreshListenable].
class _RouterNotifier extends ChangeNotifier {
  _RouterNotifier(this._ref) {
    _ref.listen(partnerAuthProvider, (_, _) => notifyListeners());
  }

  final Ref _ref;

  String? redirect(BuildContext context, GoRouterState routerState) {
    final authStatus = _ref.read(partnerAuthProvider);
    final location = routerState.matchedLocation;
    final isOnSigning = location == '/signing';

    switch (authStatus) {
      case PartnerAuthStatus.loading:
        // Stay on current route while we determine auth state.
        return null;
      case PartnerAuthStatus.unauthenticated:
        // Send to signing screen for any protected route.
        return isOnSigning ? null : '/signing';
      case PartnerAuthStatus.authenticated:
        // Already authenticated — don't stay on signing screen.
        return isOnSigning ? '/' : null;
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
      GoRoute(path: '/', name: 'home', builder: (_, _) => const HomeScreen()),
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
