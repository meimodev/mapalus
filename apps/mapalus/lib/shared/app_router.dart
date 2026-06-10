import 'package:go_router/go_router.dart';
import 'package:mapalus/app/modules/modules.dart';
import 'package:mapalus/shared/routes.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'app_router.g.dart';

@riverpod
GoRouter appRouter(Ref ref) {
  return GoRouter(
    initialLocation: '/',
    redirect: (_, state) {
      // First-run onboarding gate (REVAMP_PLAN Iter 6).
      final seen = ref.read(onboardingSeenProvider);
      final onOnboarding = state.matchedLocation == '/onboarding';
      if (!seen && !onOnboarding) return '/onboarding';
      if (seen && onOnboarding) return '/';
      return null;
    },
    routes: [
      GoRoute(
        path: '/onboarding',
        name: Routes.onboarding,
        builder: (_, _) => const OnboardingScreen(),
      ),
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
        builder: (_, state) =>
            OrderDetailScreen(order: state.extra as OrderApp?),
      ),
      GoRoute(
        path: '/order/rating',
        name: Routes.orderRating,
        builder: (_, state) =>
            OrderRatingScreen(order: state.extra as OrderApp?),
      ),
      GoRoute(
        path: '/order/help',
        name: Routes.orderHelp,
        builder: (_, state) {
          final extra = state.extra;
          final args = extra is OrderHelpArgs
              ? extra
              : OrderHelpArgs(orderId: extra as String?);
          return OrderHelpScreen(orderId: args.orderId, topic: args.topic);
        },
      ),
      GoRoute(
        path: '/account/edit',
        name: Routes.accountEdit,
        builder: (_, _) => const EditProfilScreen(),
      ),
      GoRoute(
        path: '/account/addresses',
        name: Routes.accountAddresses,
        builder: (_, _) => const AlamatTersimpanScreen(),
      ),
      GoRoute(
        path: '/account/payment-methods',
        name: Routes.accountPaymentMethods,
        builder: (_, _) => const MetodePembayaranScreen(),
      ),
      GoRoute(
        path: '/account/vouchers',
        name: Routes.accountVouchers,
        builder: (_, _) => const VoucherSayaScreen(),
      ),
      GoRoute(
        path: '/account/notifications',
        name: Routes.accountNotifications,
        builder: (_, _) => const NotifikasiPengaturanScreen(),
      ),
      GoRoute(
        path: '/account/help',
        name: Routes.accountHelp,
        builder: (_, _) => const PusatBantuanScreen(),
      ),
      GoRoute(
        path: '/account/settings',
        name: Routes.accountSettings,
        builder: (_, _) => const PengaturanScreen(),
      ),
      GoRoute(
        path: '/search',
        name: 'search',
        builder: (_, _) => const SearchScreen(),
      ),
      GoRoute(
        path: '/ordering-flow',
        name: 'ordering-flow',
        builder: (_, state) =>
            OrderingFlowScreen(initialType: state.uri.queryParameters['type']),
      ),
      GoRoute(
        path: '/notifications',
        name: 'notifications',
        builder: (_, _) => const NotificationScreen(),
      ),
      GoRoute(
        path: '/intercity',
        name: Routes.intercity,
        builder: (_, _) => const IntercityScreen(),
      ),
      GoRoute(
        path: '/intercity/no-driver',
        name: Routes.intercityNoDriver,
        builder: (_, _) => const IntercityNoDriverScreen(),
      ),
    ],
  );
}
