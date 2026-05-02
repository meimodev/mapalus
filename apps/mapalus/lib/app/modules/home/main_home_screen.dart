import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ionicons/ionicons.dart';
import 'package:mapalus/app/modules/home/widgets/widgets.dart';
import 'package:mapalus/app/modules/modules.dart';
import 'package:mapalus/shared/model/screen.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';

class MainHomeScreen extends ConsumerStatefulWidget {
  const MainHomeScreen({super.key});

  @override
  ConsumerState<MainHomeScreen> createState() => _MainHomeScreenState();
}

class _MainHomeScreenState extends ConsumerState<MainHomeScreen> {
  late final PageController _pageController = PageController(
    initialPage: 0,
    keepPage: true,
  );

  DateTime? _currentBackPressTime;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  final List<Screen> _screens = [
    Screen(
      title: 'Home',
      widget: const HomeScreen(),
      activeIconData: Ionicons.home,
      iconData: Ionicons.home_outline,
    ),
    Screen(
      title: 'Promo',
      widget: const PromoScreen(),
      activeIconData: Ionicons.pricetag,
      iconData: Ionicons.pricetag_outline,
    ),
    Screen(
      title: 'Order',
      widget: const OrderScreen(),
      activeIconData: Ionicons.cart,
      iconData: Ionicons.cart_outline,
    ),
  ];

  void _navigateTo(int index) {
    _pageController.jumpToPage(index);
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(mainHomeNotifierProvider);

    return SafeArea(
      child: Scaffold(
        body: PopScope(
          onPopInvokedWithResult: (_, _) {
            final now = DateTime.now();
            if (_currentBackPressTime == null ||
                now.difference(_currentBackPressTime!) >
                    const Duration(seconds: 2)) {
              _currentBackPressTime = now;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Tekan lagi untuk keluar'),
                  backgroundColor: BaseColor.primary3,
                  behavior: SnackBarBehavior.floating,
                ),
              );
              return;
            }
            Navigator.pop(context);
          },
          canPop: false,
          child: Column(
            children: [
              Expanded(
                child: PageView(
                  allowImplicitScrolling: false,
                  physics: const NeverScrollableScrollPhysics(),
                  controller: _pageController,
                  children: _screens.map((e) => e.widget).toList(),
                ),
              ),
              BottomNavBar(
                activeIndex: 0,
                onPressed: _navigateTo,
                screens: _screens,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
