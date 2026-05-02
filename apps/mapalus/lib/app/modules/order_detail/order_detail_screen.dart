import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapalus/app/modules/modules.dart';
import 'package:mapalus/app/widgets/widgets.dart';
import 'package:mapalus_flutter_commons/models/models.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';
import 'package:mapalus_flutter_commons/widgets/widgets.dart';

import 'widgets/widgets.dart';

class OrderDetailScreen extends ConsumerWidget {
  const OrderDetailScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final order = GoRouterState.of(context).extra as OrderApp;
    final asyncState = ref.watch(orderDetailNotifierProvider(order));

    return asyncState.when(
      data: (state) => ScreenWrapper(
        padding: EdgeInsets.zero,
        backgroundColor: BaseColor.accent,
        child: LoadingWrapper(
          loading: state.loading,
          child: Column(
            children: [
              NavigationBarCardWidget(
                order: state.order,
              ),
              Expanded(
                child: Column(
                  children: [
                    Expanded(
                      child: ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        separatorBuilder: (context, index) => Gap.h12,
                        itemCount: state.order.products.length,
                        padding: EdgeInsets.symmetric(
                          horizontal: BaseSize.w12,
                          vertical: BaseSize.h12,
                        ),
                        itemBuilder: (context, index) =>
                            CardOrderDetailItemProductWidget(
                          productOrder: state.order.products[index],
                        ),
                      ),
                    ),
                    Gap.h24,
                    OrderDataCardWidget(
                      orderApp: state.order,
                      onPressedViewMap: () => ref
                          .read(orderDetailNotifierProvider(order).notifier)
                          .onPressedViewMaps(state.order),
                      onPressedCancel: () {},
                      onPressedConfirm: () async {
                        final result = await showBottomSheetRate(
                          context: context,
                        );
                        if (result != null) {
                          ref
                              .read(orderDetailNotifierProvider(order)
                                  .notifier)
                              .onRateOrder(state.order, result);
                        }
                      },
                      onPressedSeeTransferStatus: () => ref
                          .read(orderDetailNotifierProvider(order).notifier)
                          .onPressedSeeTransferStatus(state.order),
                    ),
                    Gap.h24,
                  ],
                ),
              )
            ],
          ),
        ),
      ),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, _) => const SizedBox(),
    );
  }
}
