import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapalus_flutter_commons/models/models.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';
import 'package:mapalus_flutter_commons/widgets/widgets.dart';
import 'package:mapalus_partner/app/modules/order_detail/order_detail_controller.dart';
import 'package:mapalus_partner/app/widgets/card_order_detail_item_product.dart';

import 'widgets/widgets.dart';

class OrderDetailScreen extends ConsumerWidget {
  const OrderDetailScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncState = ref.watch(orderDetailControllerProvider);
    final state = asyncState.valueOrNull;
    final notifier = ref.read(orderDetailControllerProvider.notifier);

    if (state?.order == null) {
      final order = GoRouterState.of(context).extra as OrderApp;
      notifier.init(order);
    }

    return ScreenWrapper(
      padding: EdgeInsets.zero,
      backgroundColor: BaseColor.accent,
      child: LoadingWrapper(
        loading: state?.loading ?? true,
        child: (state?.order == null)
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  NavigationBarCardWidget(
                    order: state!.order!,
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        Expanded(
                          child: ListView.separated(
                            shrinkWrap: true,
                            physics:
                                const NeverScrollableScrollPhysics(),
                            separatorBuilder: (context, index) =>
                                Gap.h12,
                            itemCount:
                                state.order!.products.length,
                            padding: EdgeInsets.symmetric(
                              horizontal: BaseSize.w12,
                              vertical: BaseSize.h12,
                            ),
                            itemBuilder: (context, index) =>
                                CardOrderDetailItemProduct(
                              productOrder: state
                                  .order!.products[index],
                            ),
                          ),
                        ),
                        Gap.h24,
                        OrderDataCardWidget(
                          orderApp: state.order!,
                          onPressedViewPhone:
                              notifier.onPressedViewPhone,
                          onPressedViewMap:
                              notifier.onPressedViewMaps,
                          onPressedViewWhatsApp:
                              notifier.onPressedViewWhatsApp,
                          onPressedAccept:
                              notifier.onPressedAccept,
                          onPressedReject:
                              notifier.onPressedReject,
                          onPressedDeliver:
                              notifier.onPressedDeliver,
                          onPressedSeeTransferStatus:
                              notifier.onPressedSeeTransferStatus,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
