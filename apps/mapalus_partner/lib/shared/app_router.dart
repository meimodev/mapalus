import 'package:go_router/go_router.dart';
import 'package:mapalus_partner/app/modules/modules.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'app_router.g.dart';

@riverpod
GoRouter appRouter(AppRouterRef ref) {
  return GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        name: 'home',
        builder: (_, _) => const HomeScreen(),
      ),
      GoRoute(
        path: '/orders-list',
        name: 'orders-list',
        builder: (_, _) => const OrdersListScreen(),
      ),
      GoRoute(
        path: '/order-detail',
        name: 'order-detail',
        builder: (_, _) => const OrderDetailScreen(),
      ),
      GoRoute(
        path: '/product-detail',
        name: 'product-detail',
        builder: (_, _) => const ProductDetailScreen(),
      ),
      GoRoute(
        path: '/signing',
        name: 'signing',
        builder: (_, _) => const SigningScreen(),
      ),
      GoRoute(
        path: '/update-app',
        name: 'update-app',
        builder: (_, _) => const UpdateAppScreen(),
      ),
      GoRoute(
        path: '/settings',
        name: 'settings',
        builder: (_, _) => const SettingsScreen(),
      ),
      GoRoute(
        path: '/partner-settings',
        name: 'partner-settings',
        builder: (_, _) => const PartnerSettingsScreen(),
      ),
      GoRoute(
        path: '/super-admin',
        name: 'super-admin',
        builder: (_, _) => const SuperAdminScreen(),
      ),
    ],
  );
}
