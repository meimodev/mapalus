import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus/app/modules/home/widgets/widgets.dart';
import 'package:mapalus/app/modules/modules.dart';
import 'package:mapalus/shared/shared.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

/// The open tab, so other screens can choose it before going home.
class HomeTabNotifier extends Notifier<int> {
  static const orders = 1;

  @override
  int build() => 0;

  void open(int tab) => state = tab;
}

final homeTabProvider = NotifierProvider<HomeTabNotifier, int>(
  HomeTabNotifier.new,
);

/// Bottom-tab host. 3 slots: Beranda, Pesanan, Profil.
class MainHomeScreen extends ConsumerStatefulWidget {
  const MainHomeScreen({super.key});

  @override
  ConsumerState<MainHomeScreen> createState() => _MainHomeScreenState();
}

class _MainHomeScreenState extends ConsumerState<MainHomeScreen> {
  DateTime? _currentBackPressTime;

  late final PageController _pageController = PageController(
    initialPage: ref.read(homeTabProvider),
  );

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  // Pesanan (1) and Profil (2) are account-bound — gated for a Tamu. See
  // login_gate / ADR-0003.
  static const _gatedTabs = {HomeTabNotifier.orders, 2};

  void _onTabSelected(int index) async {
    if (_gatedTabs.contains(index) && ref.read(currentUserProvider) == null) {
      final ok = await requireLogin(
        context,
        ref,
        message: index == HomeTabNotifier.orders
            ? 'Masuk untuk melihat pesanan kamu.'
            : 'Masuk untuk mengakses akun kamu.',
      );
      if (!ok) return;
    }
    ref.read(homeTabProvider.notifier).open(index);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(homeTabProvider, (_, tab) => _pageController.jumpToPage(tab));
    return Scaffold(
      backgroundColor: context.colors.canvas,
      body: PopScope(
        onPopInvokedWithResult: (_, _) {
          final now = DateTime.now();
          if (_currentBackPressTime == null ||
              now.difference(_currentBackPressTime!) >
                  const Duration(seconds: 2)) {
            _currentBackPressTime = now;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'Tekan lagi untuk keluar',
                  style: context.text.body.copyWith(
                    color: context.colors.inkHi,
                  ),
                ),
                backgroundColor: context.colors.surfaceHi,
                behavior: SnackBarBehavior.floating,
              ),
            );
            return;
          }
          Navigator.pop(context);
        },
        canPop: false,
        child: Stack(
          children: [
            PageView(
              physics: const NeverScrollableScrollPhysics(),
              controller: _pageController,
              children: const [
                HomeScreen(),
                OrdersScreen(),
                AccountSettingsScreen(),
              ],
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: MapalusBottomNav(
                currentIndex: ref.watch(homeTabProvider),
                onTap: _onTabSelected,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
