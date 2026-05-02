import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';
import 'package:mapalus_flutter_commons/widgets/widgets.dart';

import 'orders_list_controller.dart';

class OrdersListScreen extends ConsumerWidget {
  const OrdersListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncState = ref.watch(ordersListControllerProvider);
    final state = asyncState.valueOrNull;

    return ScreenWrapper(
      padding: EdgeInsets.symmetric(
        horizontal: BaseSize.w24,
      ),
      child: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Gap.h24,
              IntrinsicHeight(
                child: Row(
                  children: [
                    const BackButton(
                      color: BaseColor.primary3,
                    ),
                    Gap.w12,
                    Text(
                      'Riwayat Pesanan',
                      textAlign: TextAlign.start,
                      style: BaseTypography.displayMedium.toBold.toPrimary,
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
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Pesanan tidak ditemukan',
                                style: BaseTypography.bodySmall,
                              ),
                              Gap.h12,
                              Text(
                                '-_-',
                                style: BaseTypography.bodySmall,
                              ),
                            ],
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
          Positioned(
            right: 0,
            bottom: BaseSize.h24,
            child: ButtonWidget(
              backgroundColor: BaseColor.accent,
              icon: Icons.filter_alt_rounded,
              textColor: BaseColor.primary3,
              onPressed: () async {
                final result = await showDateRangePicker(
                  context: context,
                  firstDate: DateTime(2023),
                  lastDate: DateTime.now(),
                );
                if (result != null) {
                  ref
                      .read(ordersListControllerProvider.notifier)
                      .onChangedFilterDate(result);
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}
