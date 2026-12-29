import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';
import 'package:mapalus_flutter_commons/widgets/widgets.dart';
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
    final newOrders = ref.watch(
      ordersProvider.select((state) => state.allOrders.where(isNew).length),
    );
    Widget ordersIcon(Color color) => Badge.count(
      count: newOrders,
      isLabelVisible: newOrders > 0,
      child: Icon(Icons.receipt_rounded, color: color),
    );

    return ScreenWrapper(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          Expanded(
            child: PageView(
              physics: const NeverScrollableScrollPhysics(),
              controller: _pageController,
              children: [
                DashboardScreen(onOpenOrders: () => _onNavTap(1)),
                const OrdersScreen(),
                const ProductsScreen(),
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
              selectedIndex: _currentIndex,
              destinations: [
                NavigationDestination(
                  icon: Icon(
                    Icons.dashboard_rounded,
                    color: context.colors.inkLo,
                  ),
                  selectedIcon: Icon(
                    Icons.dashboard_rounded,
                    color: context.colors.brand,
                  ),
                  label: 'Dashboard',
                ),
                NavigationDestination(
                  icon: ordersIcon(context.colors.inkLo),
                  selectedIcon: ordersIcon(context.colors.brand),
                  label: 'Pesanan',
                ),
                NavigationDestination(
                  icon: Icon(
                    Icons.inventory_2_rounded,
                    color: context.colors.inkLo,
                  ),
                  selectedIcon: Icon(
                    Icons.inventory_2_rounded,
                    color: context.colors.brand,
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
