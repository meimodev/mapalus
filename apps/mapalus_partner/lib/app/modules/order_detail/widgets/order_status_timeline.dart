import 'package:flutter/material.dart';

import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

class OrderStatusTimeline extends StatelessWidget {
  const OrderStatusTimeline({super.key, required this.order});
  final OrderApp order;

  @override
  Widget build(BuildContext context) {
    final steps = [
      _Step('Dibuat', order.createdAt, true),
      _Step('Dikonfirmasi', order.confirmedAt, order.confirmedAt != null),
      _Step('Diantar', order.deliveredAt, order.deliveredAt != null),
      _Step('Selesai', order.finishedAt, order.finishedAt != null),
    ];

    if (order.status == OrderStatus.rejected) {
      return _buildRejected();
    }

    return Container(
      padding: EdgeInsets.all(BaseSize.w12),
      decoration: BoxDecoration(
        color: BaseColor.surface,
        borderRadius: BorderRadius.circular(BaseSize.radiusMd),
        border: Border.all(color: BaseColor.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('STATUS PESANAN', style: BaseTypography.label),
          Gap.h12,
          ...List.generate(steps.length, (i) {
            final step = steps[i];
            final isLast = i == steps.length - 1;
            return _buildStep(step, isLast);
          }),
        ],
      ),
    );
  }

  Widget _buildRejected() {
    return Container(
      padding: EdgeInsets.all(BaseSize.w12),
      decoration: BoxDecoration(
        color: BaseColor.danger.withAlpha(20),
        borderRadius: BorderRadius.circular(BaseSize.radiusMd),
        border: Border.all(color: BaseColor.danger.withAlpha(60)),
      ),
      child: Row(
        children: [
          const Icon(Icons.cancel_rounded, color: BaseColor.danger, size: 24),
          Gap.w12,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pesanan Ditolak',
                  style: BaseTypography.bodyMedium.copyWith(
                    color: BaseColor.danger,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (order.cancelReason.isNotEmpty)
                  Text(
                    order.cancelReason,
                    style: BaseTypography.small.copyWith(
                      color: BaseColor.danger.withAlpha(180),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep(_Step step, bool isLast) {
    final dotColor = step.done ? BaseColor.accent : BaseColor.border;
    final lineColor = step.done
        ? BaseColor.accent.withAlpha(60)
        : BaseColor.border;
    final fmt = DateFormat('HH:mm, dd MMM');

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 24,
            child: Column(
              children: [
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: dotColor,
                  ),
                ),
                if (!isLast)
                  Expanded(child: Container(width: 2, color: lineColor)),
              ],
            ),
          ),
          Gap.w8,
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : BaseSize.h16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    step.label,
                    style: step.done
                        ? BaseTypography.bodyMedium
                        : BaseTypography.bodyMedium.toMuted,
                  ),
                  if (step.time != null)
                    Text(
                      fmt.format(step.time!),
                      style: BaseTypography.small.toMuted,
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Step {
  final String label;
  final DateTime? time;
  final bool done;
  const _Step(this.label, this.time, this.done);
}
