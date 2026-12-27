import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../app/auth/admin_auth.dart';
import '../app/auth/sign_in_screen.dart';
import '../app/modules/balances_screen.dart';
import '../app/modules/dashboard_screen.dart';
import '../app/modules/driver_approval_screen.dart';
import '../app/modules/orders_screen.dart';
import '../app/modules/partners_screen.dart';
import '../app/modules/slot_settings_screen.dart';
import '../app/shell/console_shell.dart';

/// Bridges [adminAccessProvider] to GoRouter's refreshListenable
/// so the auth redirect re-runs on sign-in / sign-out.
class _AuthRefresh extends ChangeNotifier {
  _AuthRefresh(Ref ref) {
    ref.listen(adminAccessProvider, (_, _) => notifyListeners());
  }
}

final adminRouterProvider = Provider<GoRouter>((ref) {
  final refresh = _AuthRefresh(ref);

  return GoRouter(
    initialLocation: '/',
    refreshListenable: refresh,
    redirect: (context, state) {
      // Keeps the last answer while asking again, so a renewed login does not throw anyone out.
      final isAdmin = ref.read(adminAccessProvider).value ?? false;
      final onSignIn = state.matchedLocation == '/sign-in';
      if (!isAdmin) return onSignIn ? null : '/sign-in';
      if (onSignIn) return '/';
      return null;
    },
    routes: [
      GoRoute(path: '/sign-in', builder: (_, _) => const AdminSignInScreen()),
      ShellRoute(
        builder: (_, _, child) => ConsoleShell(child: child),
        routes: [
          GoRoute(path: '/', builder: (_, _) => const DashboardScreen()),
          GoRoute(
            path: '/drivers',
            builder: (_, _) => const DriverApprovalScreen(),
          ),
          GoRoute(
            path: '/slots',
            builder: (_, _) => const SlotSettingsScreen(),
          ),
          GoRoute(path: '/partners', builder: (_, _) => const PartnersScreen()),
          GoRoute(path: '/orders', builder: (_, _) => const OrdersScreen()),
          GoRoute(path: '/balances', builder: (_, _) => const BalancesScreen()),
        ],
      ),
    ],
  );
});
