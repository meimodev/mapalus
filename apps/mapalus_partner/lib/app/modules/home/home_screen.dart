import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';
import 'package:mapalus_flutter_commons/widgets/widgets.dart';
import 'package:mapalus_partner/app/modules/auth/partner_auth_notifier.dart';
import 'package:mapalus_partner/app/modules/home/home.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _currentIndex = 0;
  final _pageController = PageController();

  void _onNavTap(int index) {
    setState(() => _currentIndex = index);
    _pageController.jumpToPage(index);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authStatus = ref.watch(partnerAuthProvider);

    ref.listen(partnerAuthProvider, (_, state) {
      if (state == PartnerAuthStatus.unauthenticated) {
        context.go('/signing');
      }
    });

    if (authStatus != PartnerAuthStatus.authenticated) {
      // Fallback: If it's already unauthenticated on the first build, listen won't fire.
      if (authStatus == PartnerAuthStatus.unauthenticated) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) context.go('/signing');
        });
      }

      return const ScreenWrapper(
        padding: EdgeInsets.zero,
        child: Center(
          child: CircularProgressIndicator(color: BaseColor.accent),
        ),
      );
    }

    return ScreenWrapper(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          Expanded(
            child: PageView(
              physics: const NeverScrollableScrollPhysics(),
              controller: _pageController,
              children: const [
                DashboardScreen(),
                OrdersScreen(),
                ProductsScreen(),
              ],
            ),
          ),
          Container(
            decoration: const BoxDecoration(
              color: BaseColor.surface,
              border: Border(
                top: BorderSide(color: BaseColor.border, width: 1),
              ),
            ),
            child: NavigationBar(
              labelBehavior:
                  NavigationDestinationLabelBehavior.onlyShowSelected,
              onDestinationSelected: _onNavTap,
              backgroundColor: BaseColor.surface,
              indicatorColor: BaseColor.accentSubtle,
              selectedIndex: _currentIndex,
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.dashboard_rounded, color: BaseColor.muted),
                  selectedIcon: Icon(
                    Icons.dashboard_rounded,
                    color: BaseColor.accent,
                  ),
                  label: 'Dashboard',
                ),
                NavigationDestination(
                  icon: Icon(Icons.receipt_rounded, color: BaseColor.muted),
                  selectedIcon: Icon(
                    Icons.receipt_rounded,
                    color: BaseColor.accent,
                  ),
                  label: 'Orders',
                ),
                NavigationDestination(
                  icon: Icon(Icons.inventory_2_rounded, color: BaseColor.muted),
                  selectedIcon: Icon(
                    Icons.inventory_2_rounded,
                    color: BaseColor.accent,
                  ),
                  label: 'Products',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
