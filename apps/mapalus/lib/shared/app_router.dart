import 'package:go_router/go_router.dart';
import 'package:mapalus/app/modules/modules.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'app_router.g.dart';

@riverpod
GoRouter appRouter(Ref ref) {
  return GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        name: 'home',
        builder: (_, _) => const MainHomeScreen(),
      ),
      GoRoute(
        path: '/signing',
        name: 'signing',
        builder: (_, _) => const SigningScreen(),
      ),
      GoRoute(
        path: '/order-detail',
        name: 'order-detail',
        builder: (_, _) => const OrderDetailScreen(),
      ),
      GoRoute(
        path: '/search',
        name: 'search',
        builder: (_, _) => const SearchScreen(),
      ),
      GoRoute(
        path: '/ordering-flow',
        name: 'ordering-flow',
        builder: (_, state) => OrderingFlowScreen(
          initialType: state.uri.queryParameters['type'],
        ),
      ),
      GoRoute(
        path: '/notifications',
        name: 'notifications',
        builder: (_, _) => const NotificationScreen(),
      ),
    ],
  );
}
