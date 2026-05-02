import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapalus/app/widgets/button_main.dart';
import 'package:mapalus/app/widgets/card_cart_item.dart';
import 'package:mapalus/app/widgets/card_navigation.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

import 'cart_controller.dart';
import 'widgets/widgets.dart';

class CartScreen extends ConsumerWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(cartNotifierProvider);

    return ScreenWrapper(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          const CardNavigation(
            title: 'Keranjang Belanja',
            isInverted: true,
          ),
          Expanded(
            child: Container(
              color: BaseColor.accent,
              child: ListView.separated(
                itemCount: state.productOrders.length,
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.symmetric(
                  horizontal: BaseSize.w12,
                  vertical: BaseSize.h12,
                ),
                separatorBuilder: (context, index) => Gap.h12,
                itemBuilder: (context, index) => CardCartItem(
                  index: index,
                  productOrder: state.productOrders[index],
                  onPressedDelete: (p) =>
                      ref.read(cartNotifierProvider.notifier).onPressedItemDelete(p),
                  onChangedQuantity: (p) =>
                      ref.read(cartNotifierProvider.notifier).onChangedQuantity(p),
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: BaseSize.w24,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Gap.h12,
                CardNoteWidget(
                  note: state.note,
                  onChangedNote: (n) =>
                      ref.read(cartNotifierProvider.notifier).onChangedNote(n),
                ),
                Gap.h12,
                Column(
                  children: [
                    _buildRowItem(context, 'Jumlah produk', state.count),
                    _buildRowItem(context, 'Jumlah berat', state.weight),
                    _buildRowItem(context, 'Total harga', state.price),
                  ],
                ),
                Gap.h12,
                ButtonMain(
                  title: 'Pengantaran & Pembayaran',
                  onPressed: () => _onPressedSetDelivery(context, ref),
                ),
                Gap.h24,
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _onPressedSetDelivery(BuildContext context, WidgetRef ref) async {
    final userRepo = ref.read(userRepoProvider);
    final user = await userRepo.getSignedUser();
    if (user == null) {
    if (context.mounted) {
      unawaited(GoRouter.of(context).pushNamed('signing'));
    }
    return;
  }
  if (context.mounted) {
    unawaited(GoRouter.of(context).pushNamed('order-summary'));
  }
  }

  Widget _buildRowItem(
    BuildContext context,
    String title,
    String value,
  ) =>
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: BaseTypography.bodySmall.copyWith(
              fontWeight: FontWeight.w300,
            ),
          ),
          Text(
            value,
            style: BaseTypography.bodySmall.copyWith(
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      );
}
