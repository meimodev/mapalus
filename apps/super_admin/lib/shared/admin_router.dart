import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../app/auth/admin_auth.dart';
import '../app/auth/sign_in_screen.dart';
import '../app/modules/balances_screen.dart';
import '../app/modules/couriers_screen.dart';
import '../app/modules/dashboard_screen.dart';
import '../app/modules/driver_approval_screen.dart';
import '../app/modules/orders_screen.dart';
import '../app/modules/partners_screen.dart';
import '../app/modules/slot_settings_screen.dart';
import '../app/modules/top_ups_screen.dart';
import '../app/modules/withdrawals_screen.dart';
import '../app/shell/console_shell.dart';

/// Bridges [adminAccessProvider] to GoRouter's refreshListenable
/// so the auth redirect re-runs on sign-in / sign-out.
class _AuthRefresh extends ChangeNotifier {
  _AuthRefresh(Ref ref) {
    ref.listen(adminAccessProvider, (_, _) => notifyListeners());
  }
}

/// Shown at once: the pages have no background, so sliding one over the other shows both.
GoRoute _menuPage(String path, Widget screen) => GoRoute(
  path: path,
  pageBuilder: (_, state) =>
      NoTransitionPage(key: state.pageKey, child: screen),
);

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
          _menuPage('/', const DashboardScreen()),
          _menuPage('/drivers', const DriverApprovalScreen()),
          _menuPage('/couriers', const CouriersScreen()),
          _menuPage('/slots', const SlotSettingsScreen()),
          _menuPage('/partners', const PartnersScreen()),
          _menuPage('/orders', const OrdersScreen()),
          _menuPage('/balances', const BalancesScreen()),
          _menuPage('/top-ups', const TopUpsScreen()),
          _menuPage('/withdrawals', const WithdrawalsScreen()),
        ],
      ),
    ],
  );
});
