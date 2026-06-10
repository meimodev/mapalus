import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_partner/app/modules/order_detail/order_detail_controller.dart';

/// Bottom action bar for the partner order detail. DS-widget rebuild (Iter 8):
/// MButton actions + MBottomSheet reject flow.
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
    final notifier = ref.read(orderDetailProvider(order.id).notifier);

    return switch (order.status) {
      OrderStatus.placed => [
        Expanded(
          child: MButton(
            label: 'Tolak',
            variant: MButtonVariant.secondary,
            full: true,
            onPressed: () => _showRejectSheet(context, notifier),
          ),
        ),
        SizedBox(width: 12.w),
        Expanded(
          flex: 2,
          child: MButton(
            label: 'Terima Pesanan',
            full: true,
            onPressed: () => _showAcceptSheet(context, notifier),
          ),
        ),
      ],
      // A self-deliver order is still merchant-carried (Tandai Diantar). A
      // needs-driver order leaves the merchant's hands: a kurir claims and
      // delivers it, so the merchant has no delivery action.
      OrderStatus.accepted =>
        order.fulfillment == FulfillmentType.needsDriver
            ? const [
                Expanded(
                  child: MToast(
                    tone: MToastTone.info,
                    title: 'Menunggu kurir',
                    message: 'Pesanan ada di antrean kurir.',
                    icon: Icons.local_shipping_outlined,
                  ),
                ),
              ]
            : [
                Expanded(
                  child: MButton(
                    label: 'Tandai Diantar',
                    full: true,
                    onPressed: notifier.markDelivered,
                  ),
                ),
              ],
      // delivered has no partner action: the consumer's rating finishes the
      // order (ADR-0005), with a 24h auto-finish backstop. The merchant must
      // not close the consumer's confirmation window.
      _ => [],
    };
  }

  void _showAcceptSheet(BuildContext context, OrderDetailNotifier notifier) {
    showMSheet(
      context: context,
      builder: (_) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const MSheetHeader(
            title: 'Terima pesanan',
            subtitle: 'Pilih cara pengantaran.',
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(20.w, 4.h, 20.w, 20.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                MButton(
                  label: 'Antar sendiri',
                  full: true,
                  onPressed: () {
                    notifier.acceptOrder(
                      fulfillment: FulfillmentType.selfDeliver,
                    );
                    Navigator.of(context).pop();
                  },
                ),
                SizedBox(height: 12.h),
                MButton(
                  label: 'Pakai kurir',
                  variant: MButtonVariant.secondary,
                  full: true,
                  onPressed: () {
                    notifier.acceptOrder(
                      fulfillment: FulfillmentType.needsDriver,
                    );
                    Navigator.of(context).pop();
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showRejectSheet(BuildContext context, OrderDetailNotifier notifier) {
    showMSheet(
      context: context,
      builder: (_) => _RejectSheet(notifier: notifier),
    );
  }
}

class _RejectSheet extends StatefulWidget {
  const _RejectSheet({required this.notifier});
  final OrderDetailNotifier notifier;

  @override
  State<_RejectSheet> createState() => _RejectSheetState();
}

class _RejectSheetState extends State<_RejectSheet> {
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const MSheetHeader(
            title: 'Tolak pesanan',
            subtitle: 'Beri tahu pelanggan alasan penolakan.',
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(20.w, 4.h, 20.w, 20.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                MField(
                  placeholder: 'Alasan penolakan…',
                  controller: _ctrl,
                  multiline: true,
                  autofocus: true,
                  onChanged: (_) => setState(() {}),
                ),
                SizedBox(height: 16.h),
                MButton(
                  label: 'Tolak pesanan',
                  variant: MButtonVariant.destructive,
                  full: true,
                  onPressed: _ctrl.text.trim().isEmpty
                      ? null
                      : () {
                          widget.notifier.rejectOrder(_ctrl.text.trim());
                          Navigator.of(context).pop();
                        },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
