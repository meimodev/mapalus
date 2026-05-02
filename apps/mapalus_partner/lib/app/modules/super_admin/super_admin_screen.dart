import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';
import 'package:mapalus_flutter_commons/widgets/widgets.dart';
import 'package:mapalus_partner/app/modules/modules.dart';

import 'widgets/widget.dart';

class SuperAdminScreen extends ConsumerWidget {
  const SuperAdminScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncState = ref.watch(superAdminControllerProvider);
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
            'Super Admin',
            textAlign: TextAlign.start,
            style: BaseTypography.displaySmall.toBold.toPrimary,
          ),
          Gap.h12,
          Container(
            decoration: BoxDecoration(border: Border.all()),
            padding: EdgeInsets.symmetric(horizontal: BaseSize.w12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Gap.h12,
                DateRangePickerWidget(
                  onChangedDate:
                      ref.read(superAdminControllerProvider.notifier).onChangedDate,
                ),
                Gap.h12,
                DropDownButtonOrderStatusWidget(
                  list: OrderStatus.values,
                  onChangeOrderStatus:
                      ref.read(superAdminControllerProvider.notifier).onChangedOrderStatus,
                ),
                Gap.h12,
              ],
            ),
          ),
          Gap.h24,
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
