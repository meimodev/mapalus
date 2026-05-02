import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapalus_flutter_commons/models/models.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';
import 'package:mapalus_flutter_commons/widgets/widgets.dart';
import 'package:mapalus_partner/app/modules/home/home.dart';
import 'package:mapalus_partner/app/widgets/card_product.dart';

class ProductsScreen extends ConsumerWidget {
  const ProductsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncState = ref.watch(homeProductsControllerProvider);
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
            'Products',
            textAlign: TextAlign.start,
            style: BaseTypography.displayLarge.toBold.toPrimary,
          ),
          Gap.h12,
          Row(
            children: [
              Expanded(
                child: InputWidget.text(
                  hint: "Cari Produk",
                  startIcon: Icons.search_rounded,
                  onChanged:
                      ref.read(homeProductsControllerProvider.notifier).onChangedSearchText,
                  backgroundColor: BaseColor.white,
                  borderColor: BaseColor.accent,
                ),
              ),
              Gap.w12,
              ButtonWidget(
                text: "+ Product",
                onPressed: () async {
                  final product =
                      await context.pushNamed<Product?>('product-detail');

                  if (product != null) {
                    ref
                        .read(homeProductsControllerProvider.notifier)
                        .addProduct(product);
                  }
                },
              ),
            ],
          ),
          Gap.h12,
          Expanded(
            child: LoadingWrapper(
              loading: state?.loading ?? true,
              child: (state?.products.isEmpty ?? true)
                  ? const Center(
                      child: Text("No Product yet -_-"),
                    )
                  : ListView.separated(
                      physics: const BouncingScrollPhysics(),
                      itemCount: state!.products.length,
                      separatorBuilder: (context, index) => Gap.h12,
                      itemBuilder: (context, index) => CardProduct(
                        product: state.products[index],
                        onPressed: (product) async {
                          await context.pushNamed(
                            'product-detail',
                            extra: product,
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
