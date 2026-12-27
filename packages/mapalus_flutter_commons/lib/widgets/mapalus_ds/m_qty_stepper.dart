import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../shared/shared.dart';

/// Mapalus DS — Quantity stepper.
///
/// Closed (qty == 0) renders a single circular brand "+" button.
/// Open renders a brand-soft pill with `-` / qty / `+`.
class MQtyStepper extends StatelessWidget {
  const MQtyStepper({
    super.key,
    required this.qty,
    required this.onAdd,
    required this.onSub,
    this.minQty = 0,
  });

  final int qty;

  /// Null when no more can be added.
  final VoidCallback? onAdd;
  final VoidCallback onSub;
  final int minQty;

  @override
  Widget build(BuildContext context) {
    if (qty <= minQty) {
      return _circle(
        onTap: onAdd,
        bg: onAdd == null ? context.colors.surfaceAlt : context.colors.brand,
        fg: onAdd == null ? context.colors.inkLo : context.colors.onBrand,
        size: 32.w,
        icon: Icons.add_rounded,
        iconSize: 18.sp,
        shadow: [
          BoxShadow(
            color: context.colors.glow.withAlpha(0x4D),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      );
    }

    return Container(
      padding: EdgeInsets.all(2.w),
      decoration: BoxDecoration(
        color: context.colors.brandSoft,
        borderRadius: BorderRadius.circular(999.r),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _circle(
            onTap: onSub,
            bg: Colors.transparent,
            fg: context.colors.brandInk,
            size: 28.w,
            icon: Icons.remove_rounded,
            iconSize: 14.sp,
          ),
          SizedBox(
            width: 22.w,
            child: Text(
              '$qty',
              textAlign: TextAlign.center,
              style: context.text.bodyStrong.copyWith(
                color: context.colors.brandInk,
                fontSize: 13.sp,
              ),
            ),
          ),
          _circle(
            onTap: onAdd,
            bg: onAdd == null
                ? context.colors.surfaceAlt
                : context.colors.brand,
            fg: onAdd == null ? context.colors.inkLo : context.colors.onBrand,
            size: 28.w,
            icon: Icons.add_rounded,
            iconSize: 14.sp,
          ),
        ],
      ),
    );
  }

  Widget _circle({
    required VoidCallback? onTap,
    required Color bg,
    required Color fg,
    required double size,
    required IconData icon,
    required double iconSize,
    List<BoxShadow> shadow = const [],
  }) {
    return GestureDetector(
      onTap: onTap ?? () {}, // so the tap does not reach the card behind it
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: bg,
          shape: BoxShape.circle,
          boxShadow: shadow,
        ),
        alignment: Alignment.center,
        child: Icon(icon, color: fg, size: iconSize),
      ),
    );
  }
}
