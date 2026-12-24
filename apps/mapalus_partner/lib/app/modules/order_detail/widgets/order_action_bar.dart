import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_partner/app/modules/order_detail/widgets/order_decision_sheets.dart';
import 'package:mapalus_partner/app/widgets/widgets.dart';

/// Bottom action bar for the partner order detail. DS-widget rebuild (Iter 8):
/// MButton actions + MBottomSheet flows. Only for the order's own merchant; a kurir acts from their
/// dashboard.
class OrderActionBar extends ConsumerWidget {
  const OrderActionBar({super.key, required this.order});

  final OrderApp order;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final actions = _buildActions(context, ref);
    if (actions.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 12.h),
      decoration: const BoxDecoration(
        color: BaseColor.surface,
        border: Border(top: BorderSide(color: BaseColor.border)),
      ),
      child: SafeArea(top: false, child: Row(children: actions)),
    );
  }

  List<Widget> _buildActions(BuildContext context, WidgetRef ref) {
    if (ref.watch(currentUserProvider)?.partnerId != order.partnerId) {
      return const [];
    }

    return switch (order.status) {
      OrderStatus.placed => [
        Expanded(
          child: MButton(
            label: 'Tolak',
            variant: MButtonVariant.secondary,
            full: true,
            onPressed: () => showRejectSheet(context, order),
          ),
        ),
        SizedBox(width: 12.w),
        Expanded(
          flex: 2,
          child: MButton(
            label: 'Terima Pesanan',
            full: true,
            onPressed: () => showAcceptSheet(context, order),
          ),
        ),
      ],
      // A self-deliver order is still merchant-carried (Tandai Diantar). A
      // needs-driver order leaves the merchant's hands: a kurir claims and
      // delivers it, so the merchant can only cancel, until a kurir has it.
      OrderStatus.accepted =>
        order.fulfillment == FulfillmentType.needsDriver
            ? [
                const Expanded(
                  child: MToast(
                    tone: MToastTone.info,
                    title: 'Menunggu kurir',
                    message: 'Pesanan ada di antrean kurir.',
                    icon: Icons.local_shipping_outlined,
                  ),
                ),
                SizedBox(width: 12.w),
                MButton(
                  label: 'Batalkan',
                  size: MButtonSize.sm,
                  variant: MButtonVariant.secondary,
                  onPressed: () => showCancelSheet(context, order),
                ),
              ]
            : [
                Expanded(
                  child: AsyncButton(
                    label: 'Tandai Diantar',
                    action: () =>
                        ref.read(orderRepoProvider).markDelivered(order.id),
                  ),
                ),
              ],
      // delivered has no partner action: the consumer's rating finishes the
      // order (ADR-0005), with a 24h auto-finish backstop. The merchant must
      // not close the consumer's confirmation window.
      _ => [],
    };
  }
}
