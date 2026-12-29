import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../shared/shared.dart';

/// Mapalus DS — Swipe-to-confirm slider (driver app). Goes back to its start when [onConfirmed] is done
/// and it is still on screen.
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
  final FutureOr<void> Function() onConfirmed;

  @override
  State<MSwipeToConfirm> createState() => _MSwipeToConfirmState();
}

class _MSwipeToConfirmState extends State<MSwipeToConfirm> {
  double _drag = 0;
  bool _confirmed = false;

  Future<void> _confirm(double maxDrag) async {
    if (_confirmed) return;
    setState(() {
      _drag = maxDrag;
      _confirmed = true;
    });
    try {
      await widget.onConfirmed();
    } finally {
      if (mounted) {
        setState(() {
          _drag = 0;
          _confirmed = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final thumb = widget.height.w - 8;
        // 4 at each end, and the border.
        final maxDrag = constraints.maxWidth - thumb - 8.w - 2;
        final progress = (_drag / maxDrag).clamp(0.0, 1.0);
        final text = _confirmed
            ? (widget.confirmedLabel ?? widget.label)
            : widget.label;
        final label = Center(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: thumb + 8.w),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                text,
                style: context.text.button.copyWith(
                  color: _confirmed ? context.colors.brand : context.colors.ink,
                ),
              ),
            ),
          ),
        );
        final slider = Container(
          height: widget.height.h,
          decoration: BoxDecoration(
            color: context.colors.surfaceAlt,
            borderRadius: BorderRadius.circular(widget.height.r),
            border: Border.all(color: context.colors.border),
          ),
          child: Stack(
            children: [
              // The fill is dark in both modes: it slides over the label, and the last word is on top.
              if (!_confirmed) label,
              Positioned.fill(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(widget.height.r),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: progress.clamp(0.0, 1.0),
                      child: Container(color: context.colors.brandTile),
                    ),
                  ),
                ),
              ),
              if (_confirmed) label,
              Positioned(
                left: 4.w + _drag,
                top: 4.h,
                bottom: 4.h,
                child: GestureDetector(
                  onHorizontalDragUpdate: (d) {
                    if (_confirmed) return;
                    setState(() {
                      _drag = (_drag + d.delta.dx).clamp(0.0, maxDrag);
                    });
                  },
                  onHorizontalDragEnd: (_) {
                    if (_confirmed) return;
                    if (_drag >= maxDrag * 0.85) {
                      _confirm(maxDrag);
                    } else {
                      setState(() => _drag = 0);
                    }
                  },
                  child: Container(
                    width: thumb,
                    decoration: BoxDecoration(
                      color: context.colors.brand,
                      shape: BoxShape.circle,
                      boxShadow: context.colors.glow(12, 4),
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
        // A screen reader cannot slide: it activates it like a button.
        return Semantics(
          button: true,
          label: text,
          onTap: _confirmed ? null : () => _confirm(maxDrag),
          excludeSemantics: true,
          child: slider,
        );
      },
    );
  }
}
