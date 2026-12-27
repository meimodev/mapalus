import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../shared/shared.dart';

/// Mapalus DS — Swipe-to-confirm slider (driver app).
class MSwipeToConfirm extends StatefulWidget {
  const MSwipeToConfirm({
    super.key,
    required this.label,
    required this.onConfirmed,
    this.confirmedLabel,
    this.icon,
    this.height = 56,
  });

  final String label;
  final String? confirmedLabel;
  final IconData? icon;
  final double height;
  final VoidCallback onConfirmed;

  @override
  State<MSwipeToConfirm> createState() => _MSwipeToConfirmState();
}

class _MSwipeToConfirmState extends State<MSwipeToConfirm> {
  double _drag = 0;
  bool _confirmed = false;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxDrag = constraints.maxWidth - 48.w;
        final progress = (_drag / maxDrag).clamp(0.0, 1.0);
        return Container(
          height: widget.height.h,
          decoration: BoxDecoration(
            color: context.colors.surfaceAlt,
            borderRadius: BorderRadius.circular(widget.height.r),
            border: Border.all(color: context.colors.border),
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(widget.height.r),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: progress.clamp(0.0, 1.0),
                      child: Container(color: context.colors.brandSoft),
                    ),
                  ),
                ),
              ),
              Center(
                child: Text(
                  _confirmed
                      ? (widget.confirmedLabel ?? widget.label)
                      : widget.label,
                  style: context.text.button.copyWith(
                    color: _confirmed
                        ? context.colors.brandInk
                        : context.colors.ink,
                  ),
                ),
              ),
              Positioned(
                left: 4.w + _drag,
                top: 4.h,
                bottom: 4.h,
                child: GestureDetector(
                  onHorizontalDragUpdate: (d) {
                    setState(() {
                      _drag = (_drag + d.delta.dx).clamp(0.0, maxDrag);
                    });
                  },
                  onHorizontalDragEnd: (_) {
                    if (_drag >= maxDrag * 0.85) {
                      setState(() {
                        _drag = maxDrag;
                        _confirmed = true;
                      });
                      widget.onConfirmed();
                    } else {
                      setState(() => _drag = 0);
                    }
                  },
                  child: Container(
                    width: widget.height.w - 8,
                    decoration: BoxDecoration(
                      color: context.colors.brand,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: context.colors.glow,
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      widget.icon ?? Icons.arrow_forward_rounded,
                      color: context.colors.onBrand,
                      size: 22.sp,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
