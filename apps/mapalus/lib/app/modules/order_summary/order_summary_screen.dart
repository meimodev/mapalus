import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapalus/app/modules/modules.dart';
import 'package:mapalus/app/widgets/widgets.dart';
import 'package:mapalus/shared/shared.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

import 'widgets/widgets.dart';

class OrderSummaryScreen extends ConsumerWidget {
  const OrderSummaryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncState = ref.watch(orderSummaryNotifierProvider);
    final state = asyncState.valueOrNull;

    return ScreenWrapper(
      backgroundColor: BaseColor.white,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const CardNavigation(
            title: 'Ringkasan Pesanan',
            isInverted: false,
          ),
          Expanded(
            child: LoadingWrapper(
              loading: state?.selectionLoading ?? true,
              child: state == null
                  ? const SizedBox()
                  : SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: EdgeInsets.symmetric(
                        horizontal: BaseSize.w24,
                        vertical: BaseSize.h12,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Column(
                            mainAxisAlignment: MainAxisAlignment.start,
                            children: [
                              Gap.h24,
                              CardOrderSummaryItemWidget(
                                title: "Lokasi Pengantaran",
                                value:
                                    state.deliveryLocation?.place ?? '',
                                onPressed: () async {
                                  Location? args;
                                  if (state.user?.partnerId != null) {
                                    final partner = await ref
                                        .read(partnerRepoProvider)
                                        .getPartners(
                                          GetPartnerRequest(
                                            partnerId: state
                                                .products
                                                .first
                                                .product
                                                .partnerId,
                                          ),
                                        );
                                    args = partner!.location;
                                  }

                                  if (state.deliveryLocation != null) {
                                    args = state.deliveryLocation!;
                                  }

                                  if (!context.mounted) return;
                                  final location =
                                      await context.pushNamed<Location>(
                                    Routes.location,
                                    extra: args?.toJson(),
                                  );

                                  if (location != null) {
                                    ref
                                        .read(orderSummaryNotifierProvider
                                            .notifier)
                                        .onSelectedDeliveryLocation(location);
                                  }
                                },
                              ),
                              Gap.h12,
                              CardOrderSummaryItemWidget(
                                title: "Waktu Pengantaran",
                                onPressed: () async {
                                  await showDialogDeliveryTimeWidget(
                                    context: context,
                                    onValueSelected: ref
                                        .read(orderSummaryNotifierProvider
                                            .notifier)
                                        .onSelectedDeliveryTime,
                                  );
                                },
                                value: state.deliveryTimeText ?? '',
                              ),
                              Gap.h12,
                              CardOrderSummaryItemWidget(
                                title: "Pembayaran",
                                onPressed: () async {
                                  await showDialogPaymentWidget(
                                    context: context,
                                    onValueSelected: ref
                                        .read(orderSummaryNotifierProvider
                                            .notifier)
                                        .onSelectedPayment,
                                  );
                                },
                                value: state.paymentMethodText ?? "",
                              ),
                              Gap.h12,
                              CardOrderSummaryItemWidget(
                                title: "Voucher",
                                value: state.voucher?.code ?? "",
                                onPressed: () async {
                                  await showDialogVoucherWidget(
                                    context: context,
                                    onValueSelected: ref
                                        .read(orderSummaryNotifierProvider
                                            .notifier)
                                        .onSelectedVoucher,
                                  );
                                },
                              ),
                              Gap.h24,
                              OrderSummaryCounterItemWidget(
                                title: 'Produk',
                                value: state.products.isEmpty
                                    ? ''
                                    : state.productPrice
                                        .formatNumberToCurrency(),
                                subTitle:
                                    "${state.products.length} Produk",
                              ),
                              Gap.h4,
                              state.deliveryLocation == null
                                  ? const SizedBox()
                                  : OrderSummaryCounterItemWidget(
                                      title: 'Pengiriman',
                                      value: state.deliveryFee
                                          .formatNumberToCurrency(),
                                    ),
                              Gap.h4,
                              state.voucher == null
                                  ? const SizedBox()
                                  : OrderSummaryCounterItemWidget(
                                      toPrimary: true,
                                      title: 'Diskon',
                                      value:
                                          "- ${state.discountedValue.formatNumberToCurrency()}",
                                    ),
                            ],
                          ),
                          Gap.h12,
                          Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.stretch,
                            children: [
                              Container(
                                color: BaseColor.primaryText,
                                height: 2,
                              ),
                              Gap.h8,
                              state.voucher == null
                                  ? const SizedBox()
                                  : Text(
                                      (state.total +
                                              state.discountedValue)
                                          .formatNumberToCurrency(),
                                      style: BaseTypography.caption.copyWith(
                                        fontWeight: FontWeight.w400,
                                        decoration:
                                            TextDecoration.lineThrough,
                                      ),
                                      textAlign: TextAlign.end,
                                    ),
                              OrderSummaryCounterItemWidget(
                                toBold: true,
                                title: 'Total Pembayaran',
                                value: state.total
                                    .formatNumberToCurrency(),
                              ),
                            ],
                          ),
                          Gap.h48,
                          ButtonMain(
                            title: "Buat Pesanan",
                            onPressed: () => ref
                                .read(orderSummaryNotifierProvider
                                    .notifier)
                                .onPressedMakeOrder(),
                            enable: state.enableMainButton,
                          ),
                        ],
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
