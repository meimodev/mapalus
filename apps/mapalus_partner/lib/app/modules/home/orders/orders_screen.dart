import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';
import 'package:mapalus_flutter_commons/widgets/widgets.dart';
import 'package:mapalus_partner/app/modules/home/home.dart';

class OrdersScreen extends ConsumerWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncState = ref.watch(homeOrdersControllerProvider);
    final state = asyncState.valueOrNull;

    return ScreenWrapper(
      padding: EdgeInsets.symmetric(
        horizontal: BaseSize.w24,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Gap.h24,
          Text(
            'Orders',
            textAlign: TextAlign.start,
            style: BaseTypography.displayLarge.toBold.toPrimary,
          ),
          Gap.h12,
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Text(
                    DateTime.now().EEEEddMMMyyyy,
                    textAlign: TextAlign.start,
                    style: BaseTypography.bodySmall,
                  ),
                ),
                ButtonWidget(
                  text: "Semua Pesanan",
                  onPressed: () => context.pushNamed('orders-list'),
                ),
              ],
            ),
          ),
          Gap.h12,
          Expanded(
            child: LoadingWrapper(
              loading: state?.loading ?? true,
              child: (state?.orders.isEmpty ?? true)
                  ? Center(
                      child: Text(
                        'Belum ada pesanan untuk hari ini',
                        style: BaseTypography.bodySmall,
                      ),
                    )
                  : ListView.separated(
                      physics: const BouncingScrollPhysics(),
                      itemCount: state!.orders.length,
                      separatorBuilder: (context, index) => Gap.h12,
                      itemBuilder: (context, index) => CardOrder(
                        order: state.orders[index],
                        onPressed: () {
                          context.pushNamed(
                            'order-detail',
                            extra: state.orders[index],
                          );
                        },
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
