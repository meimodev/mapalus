import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_partner/app/modules/order_detail/order_detail_controller.dart';

class OrderActionBar extends ConsumerWidget {
  const OrderActionBar({super.key, required this.order});

  final OrderApp order;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final actions = _buildActions(context, ref);
    if (actions.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: BaseSize.w24,
        vertical: BaseSize.h12,
      ),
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
          child: _ActionButton(
            label: 'Tolak',
            color: BaseColor.danger,
            onPressed: () => _showRejectDialog(context, notifier),
          ),
        ),
        Gap.w12,
        Expanded(
          flex: 2,
          child: _ActionButton(
            label: 'Terima Pesanan',
            color: BaseColor.success,
            filled: true,
            onPressed: notifier.acceptOrder,
          ),
        ),
      ],
      OrderStatus.accepted => [
        Expanded(
          child: _ActionButton(
            label: 'Tandai Diantar',
            color: BaseColor.accent,
            filled: true,
            onPressed: notifier.markDelivered,
          ),
        ),
      ],
      OrderStatus.delivered => [
        Expanded(
          child: _ActionButton(
            label: 'Selesaikan Pesanan',
            color: BaseColor.success,
            filled: true,
            onPressed: notifier.markFinished,
          ),
        ),
      ],
      _ => [],
    };
  }

  void _showRejectDialog(BuildContext context, OrderDetailNotifier notifier) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: BaseColor.surface,
        title: Text('Tolak Pesanan', style: BaseTypography.heading),
        content: TextField(
          controller: controller,
          style: BaseTypography.body,
          maxLines: 3,
          decoration: InputDecoration(
            hintText: 'Alasan penolakan...',
            hintStyle: BaseTypography.body.toMuted,
            filled: true,
            fillColor: BaseColor.background,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(BaseSize.radiusMd),
              borderSide: const BorderSide(color: BaseColor.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(BaseSize.radiusMd),
              borderSide: const BorderSide(color: BaseColor.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(BaseSize.radiusMd),
              borderSide: const BorderSide(color: BaseColor.accent),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text('Batal', style: BaseTypography.body.toMuted),
          ),
          TextButton(
            onPressed: () {
              final reason = controller.text.trim();
              if (reason.isEmpty) return;
              notifier.rejectOrder(reason);
              Navigator.of(ctx).pop();
            },
            child: Text(
              'Tolak',
              style: BaseTypography.body.copyWith(color: BaseColor.danger),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.label,
    required this.color,
    required this.onPressed,
    this.filled = false,
  });

  final String label;
  final Color color;
  final VoidCallback onPressed;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPressed,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.symmetric(vertical: BaseSize.h12),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: filled ? color : color.withAlpha(25),
          borderRadius: BorderRadius.circular(BaseSize.radiusMd),
          border: Border.all(color: color.withAlpha(80)),
        ),
        child: Text(
          label,
          style: BaseTypography.button.copyWith(
            color: filled ? BaseColor.white : color,
          ),
        ),
      ),
    );
  }
}
