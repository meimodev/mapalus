import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapalus/app/modules/modules.dart';
import 'package:mapalus/app/widgets/button_main.dart';
import 'package:mapalus/shared/shared.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

class OrderingScreen extends ConsumerWidget {
  const OrderingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final order = GoRouterState.of(context).extra as OrderApp;
    final asyncState = ref.watch(orderingNotifierProvider(order));
    final state = asyncState.valueOrNull;

    final isTransfer = order.payment.method == PaymentMethod.transfer;
    return ScreenWrapper(
      padding: EdgeInsets.symmetric(
        horizontal: BaseSize.w24,
      ),
      child: LoadingWrapper(
        loading: state?.isLoading ?? true,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.max,
          children: [
            SvgPicture.asset(
              'assets/vectors/order-received.svg',
              height: BaseSize.customWidth(120),
              width: BaseSize.customWidth(120),
            ),
            Gap.h24,
            Text(
              'Yey! Pesanan anda sudah masuk',
              style: BaseTypography.bodyLarge.toBold,
              textAlign: TextAlign.center,
            ),
            Gap.h12,
            isTransfer
                ? Column(
                    children: [
                      Text(
                        'Silahkan lakukan transfer sesuai arahan admin ya',
                        style: BaseTypography.bodyMedium.w300,
                        textAlign: TextAlign.center,
                      ),
                      Gap.h24,
                      ButtonWidget(
                        text: "Transfer",
                        textStyle: BaseTypography.bodyLarge.bold,
                        onPressed: () => context.pushNamed(
                          Routes.orderDetail,
                          extra: order,
                        ),
                      ),
                    ],
                  )
                : Column(
                    children: [
                      Text(
                        'Tunggu sebentar yaaaaa',
                        style: BaseTypography.bodyLarge.w300,
                        textAlign: TextAlign.center,
                      ),
                      Text(
                        'Andai akan segera dihubungi partner kami',
                        style: BaseTypography.bodyLarge.w300,
                        textAlign: TextAlign.center,
                      ),
                      Gap.h24,
                      ButtonMain(
                        title: "Lihat Pesanan",
                        onPressed: () => context.pushNamed(
                          Routes.orderDetail,
                          extra: order,
                        ),
                      ),
                    ],
                  ),
          ],
        ),
      ),
    );
  }
}
