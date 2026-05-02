import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';
import 'package:mapalus_flutter_commons/widgets/widgets.dart';
import 'package:mapalus_partner/app/modules/modules.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncState = ref.watch(homeControllerProvider);
    final state = asyncState.valueOrNull;
    final notifier = ref.read(homeControllerProvider.notifier);

    return ScreenWrapper(
      padding: EdgeInsets.zero,
      child: LoadingWrapper(
        loading: state?.loading ?? true,
        child: Column(
          children: [
            Expanded(
              child: PageView(
                physics: const NeverScrollableScrollPhysics(),
                controller: notifier.pageViewController,
                onPageChanged: notifier.onPageViewChanged,
                children: const [
                  DashboardScreen(),
                  OrdersScreen(),
                  ProductsScreen(),
                ],
              ),
            ),
            NavigationBar(
              labelBehavior:
                  NavigationDestinationLabelBehavior.onlyShowSelected,
              onDestinationSelected: notifier.onPressedNavigationButton,
              indicatorColor: BaseColor.primary3,
              selectedIndex: state?.currentPageIndex ?? 0,
              destinations: const <Widget>[
                NavigationDestination(
                  icon: Icon(
                    Icons.apps_rounded,
                  ),
                  label: 'Dashboard',
                ),
                NavigationDestination(
                  icon: Icon(Icons.receipt_rounded),
                  label: 'Orders',
                ),
                NavigationDestination(
                  icon: Icon(Icons.inventory_2_rounded),
                  label: 'Products',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
