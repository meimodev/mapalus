import 'package:go_router/go_router.dart';
import 'package:mapalus/app/modules/modules.dart';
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
        builder: (_, _) => const MainHomeScreen(),
      ),
      GoRoute(
        path: '/account-setting',
        name: 'account-setting',
        builder: (_, _) => const AccountSettingsScreen(),
      ),
      GoRoute(
        path: '/orders',
        name: 'orders',
        builder: (_, _) => const OrdersScreen(),
      ),
      GoRoute(
        path: '/order-detail',
        name: 'order-detail',
        builder: (_, _) => const OrderDetailScreen(),
      ),
      GoRoute(
        path: '/cart',
        name: 'cart',
        builder: (_, _) => const CartScreen(),
      ),
      GoRoute(
        path: '/location',
        name: 'location',
        builder: (_, _) => const LocationScreen(),
      ),
      GoRoute(
        path: '/ordering',
        name: 'ordering',
        builder: (_, _) => const OrderingScreen(),
      ),
      GoRoute(
        path: '/order-summary',
        name: 'order-summary',
        builder: (_, _) => const OrderSummaryScreen(),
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
        path: '/payment',
        name: 'payment',
        builder: (_, _) => const PaymentScreen(),
      ),
      GoRoute(
        path: '/grocery',
        name: 'grocery',
        builder: (_, _) => const GroceryScreen(),
      ),
      GoRoute(
        path: '/food',
        name: 'food',
        builder: (_, _) => const FoodScreen(),
      ),
      GoRoute(
        path: '/laundry',
        name: 'laundry',
        builder: (_, _) => const LaundryScreen(),
      ),
      GoRoute(
        path: '/search',
        name: 'search',
        builder: (_, _) => const SearchScreen(),
      ),
    ],
  );
}
