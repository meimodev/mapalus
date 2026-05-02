import 'dart:developer' show log;

import 'package:flutter/material.dart' hide SearchController;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus/app/modules/modules.dart';
import 'package:mapalus/app/widgets/widgets.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';
import 'package:mapalus_flutter_commons/widgets/widgets.dart';

class SearchScreen extends ConsumerWidget {
  const SearchScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stateAsync = ref.watch(searchNotifierProvider(null));

    return ScreenWrapper(
      padding: EdgeInsets.zero,
      child: Stack(
        children: [
          Column(
            children: [
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: BaseSize.w12,
                  vertical: BaseSize.h12,
                ),
                color: BaseColor.white,
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: const BackButtonIcon(),
                    ),
                    Gap.w12,
                    Expanded(
                      child: CardSearchBar(
                        onChanged: (val) =>
                            ref.read(searchNotifierProvider(null).notifier).onChangedSearchText(val),
                        onSubmitted: (val) {},
                        autoFocus: true,
                      ),
                    ),
                  ],
                ),
              ),
              Gap.h12,
              Expanded(
                child: stateAsync.when(
                  data: (state) => LoadingWrapper(
                    loading: state.loading,
                    child: GridView.builder(
                      padding: EdgeInsets.symmetric(
                        horizontal: BaseSize.w12,
                      ),
                      scrollDirection: Axis.vertical,
                      itemCount: state.products.length,
                      physics: const BouncingScrollPhysics(),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        mainAxisExtent: BaseSize.customHeight(245),
                        crossAxisSpacing: BaseSize.w12,
                        mainAxisSpacing: BaseSize.h12,
                      ),
                      itemBuilder: (context, index) => CardProduct(
                        onPressed: (v) => log('onPressed: $v'),
                        product: state.products[index],
                      ),
                    ),
                  ),
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (e, _) => Center(child: Text('Error: $e')),
                ),
              ),
            ],
          ),
          Positioned(
            bottom: BaseSize.h24,
            left: BaseSize.w24,
            right: BaseSize.w24,
            child: stateAsync.valueOrNull != null
                ? CardCartPeak(
                    productOrders: stateAsync.valueOrNull!.productOrders,
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}
