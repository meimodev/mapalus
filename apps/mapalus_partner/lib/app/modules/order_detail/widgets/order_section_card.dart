import 'package:flutter/material.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

/// Reusable section card for the order detail screen. DS-widget rebuild (Iter 8):
/// built on MCard.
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
    return MCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 14, color: context.colors.inkLo),
                Gap.w4,
              ],
              Expanded(child: Text(label, style: context.text.overline)),
            ],
          ),
          Gap.h8,
          child,
        ],
      ),
    );
  }
}
