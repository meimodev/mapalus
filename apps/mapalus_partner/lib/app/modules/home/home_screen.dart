import 'package:flutter/material.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';
import 'package:mapalus_flutter_commons/widgets/widgets.dart';
import 'package:mapalus_partner/app/modules/home/home.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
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
            decoration: BoxDecoration(
              color: context.colors.surface,
              border: Border(
                top: BorderSide(color: context.colors.border, width: 1),
              ),
            ),
            child: NavigationBar(
              labelBehavior:
                  NavigationDestinationLabelBehavior.onlyShowSelected,
              onDestinationSelected: _onNavTap,
              backgroundColor: context.colors.surface,
              indicatorColor: context.colors.brandSoft,
              selectedIndex: _currentIndex,
              destinations: [
                NavigationDestination(
                  icon: Icon(
                    Icons.dashboard_rounded,
                    color: context.colors.inkLo,
                  ),
                  selectedIcon: Icon(
                    Icons.dashboard_rounded,
                    color: context.colors.brandInk,
                  ),
                  label: 'Dashboard',
                ),
                NavigationDestination(
                  icon: Icon(
                    Icons.receipt_rounded,
                    color: context.colors.inkLo,
                  ),
                  selectedIcon: Icon(
                    Icons.receipt_rounded,
                    color: context.colors.brandInk,
                  ),
                  label: 'Pesanan',
                ),
                NavigationDestination(
                  icon: Icon(
                    Icons.inventory_2_rounded,
                    color: context.colors.inkLo,
                  ),
                  selectedIcon: Icon(
                    Icons.inventory_2_rounded,
                    color: context.colors.brandInk,
                  ),
                  label: 'Produk',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
