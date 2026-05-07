import 'package:flutter/material.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';

/// Reusable section card for the order detail screen.
class OrderSectionCard extends StatelessWidget {
  const OrderSectionCard({
    super.key,
    required this.label,
    required this.child,
    this.icon,
  });

  final String label;
  final Widget child;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(BaseSize.w12),
      decoration: BoxDecoration(
        color: BaseColor.surface,
        borderRadius: BorderRadius.circular(BaseSize.radiusMd),
        border: Border.all(color: BaseColor.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 14, color: BaseColor.muted),
                Gap.w4,
              ],
              Text(label, style: BaseTypography.label),
            ],
          ),
          Gap.h8,
          child,
        ],
      ),
    );
  }
}
