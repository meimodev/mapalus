// ignore_for_file: invalid_use_of_protected_member

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapalus/app/modules/modules.dart';
import 'package:mapalus/app/widgets/widgets.dart';
import 'package:mapalus/shared/shared.dart';
import 'package:mapalus_flutter_commons/models/models.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';
import 'package:mapalus_flutter_commons/widgets/widgets.dart';

import 'widgets/widgets.dart';

class FoodScreen extends ConsumerWidget {
  const FoodScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncState = ref.watch(foodNotifierProvider);
    final state = asyncState.valueOrNull;

    return ScreenWrapper(
      padding: EdgeInsets.zero,
      child: Stack(
        children: [
          LoadingWrapper(
            loading: state?.loading ?? true,
            child: state == null
                ? const SizedBox()
                : CustomScrollView(
                    physics: const BouncingScrollPhysics(),
                    slivers: [
                      const FoodScreenAppBar(),
                      SliverPadding(
                        padding: EdgeInsets.symmetric(
                          vertical: BaseSize.h12,
                        ),
                      ),
                      SliverListViewSeparated<Partner>(
                        title: 'Best Partners in town',
                        list: state.partners,
                        itemBuilder:
                            (BuildContext context, item, int index) =>
                                CardPartner(
                          partner: item,
                          onPressed: (Partner partner) {
                            context.pushNamed(
                              Routes.search,
                              extra: partner.id,
                            );
                          },
                        ),
                        separatorBuilder:
                            (BuildContext context, int index) =>
                                Gap.w8,
                      ),
                      SliverPadding(
                        padding: EdgeInsets.symmetric(
                          vertical: BaseSize.h24,
                        ),
                      ),
                      SliverListViewSeparated<Product>(
                        title: 'Legendary Products',
                        list: state.products,
                        itemBuilder:
                            (BuildContext context, item, int index) =>
                                CardProduct(
                          product: item,
                        ),
                        separatorBuilder:
                            (BuildContext context, int index) =>
                                Gap.w8,
                      ),
                      SliverPadding(
                        padding: EdgeInsets.symmetric(
                          vertical: BaseSize.h36,
                        ),
                      ),
                    ],
                  ),
          ),
          Positioned(
            bottom: BaseSize.h24,
            left: BaseSize.w24,
            right: BaseSize.w24,
            child: state?.productOrders != null
                ? CardCartPeak(
                    productOrders: state!.productOrders,
                  )
                : const SizedBox(),
          ),
        ],
      ),
    );
  }
}
