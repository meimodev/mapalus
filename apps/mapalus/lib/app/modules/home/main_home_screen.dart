import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus/app/modules/home/widgets/widgets.dart';
import 'package:mapalus/app/modules/modules.dart';
import 'package:mapalus/shared/shared.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

/// Bottom-tab host. 4 slots: Beranda, Cari, Pesanan, Profil.
class MainHomeScreen extends ConsumerStatefulWidget {
  const MainHomeScreen({super.key});

  @override
  ConsumerState<MainHomeScreen> createState() => _MainHomeScreenState();
}

class _MainHomeScreenState extends ConsumerState<MainHomeScreen> {
  int _currentIndex = 0;
  DateTime? _currentBackPressTime;

  late final PageController _pageController = PageController(initialPage: 0);

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  // Pesanan (2) and Profil (3) are account-bound — gated for a Tamu. See
  // login_gate / ADR-0003.
  static const _gatedTabs = {2, 3};

  void _onTabSelected(int index) async {
    if (_gatedTabs.contains(index) && ref.read(currentUserProvider) == null) {
      final ok = await requireLogin(
        context,
        ref,
        message: index == 2
            ? 'Masuk untuk melihat pesanan kamu.'
            : 'Masuk untuk mengakses akun kamu.',
      );
      if (!ok) return;
    }
    setState(() => _currentIndex = index);
    _pageController.jumpToPage(index);
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(mainHomeProvider);

    return Scaffold(
      backgroundColor: BaseColor.canvas,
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
                  style: BaseTypography.body.copyWith(color: BaseColor.inkHi),
                ),
                backgroundColor: BaseColor.surfaceHi,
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
                SearchScreen(),
                OrdersScreen(),
                AccountSettingsScreen(),
              ],
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: MapalusBottomNav(
                currentIndex: _currentIndex,
                onTap: _onTabSelected,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
