import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../shared/shared.dart';

enum MButtonVariant { primary, secondary, tertiary, destructive }

enum MButtonSize { sm, md, lg }

/// Mapalus Design System — Primary button.
///
/// Maps to `MButton` from `components.jsx`.
class MButton extends StatefulWidget {
  const MButton({
    super.key,
    required this.label,
    this.onPressed,
    this.variant = MButtonVariant.primary,
    this.size = MButtonSize.md,
    this.full = false,
    this.loading = false,
    this.leading,
    this.trailing,
  });

  final String label;
  final VoidCallback? onPressed;
  final MButtonVariant variant;
  final MButtonSize size;
  final bool full;
  final bool loading;
  final Widget? leading;
  final Widget? trailing;

  @override
  State<MButton> createState() => _MButtonState();
}

class _MButtonState extends State<MButton> {
  bool _hover = false;

  ({
    double height,
    double padX,
    double radius,
    double gap,
    double fontSize,
    double lineHeight,
  })
  _sizing() {
    switch (widget.size) {
      case MButtonSize.sm:
        return (
          height: 36.h,
          padX: 14.w,
          radius: 12.r,
          gap: 6.w,
          fontSize: 13.sp,
          lineHeight: 16 / 13,
        );
      case MButtonSize.md:
        return (
          height: 48.h,
          padX: 18.w,
          radius: 16.r,
          gap: 8.w,
          fontSize: 15.sp,
          lineHeight: 20 / 15,
        );
      case MButtonSize.lg:
        return (
          height: 56.h,
          padX: 22.w,
          radius: 16.r,
          gap: 10.w,
          fontSize: 16.sp,
          lineHeight: 22 / 16,
        );
    }
  }

  ({Color bg, Color fg, Color hover, Color border, List<BoxShadow> shadow})
  _palette() {
    switch (widget.variant) {
      case MButtonVariant.primary:
        return (
          bg: BaseColor.brand,
          fg: BaseColor.onBrand,
          hover: BaseColor.brandHi,
          border: BaseColor.transparent,
          shadow: const [
            BoxShadow(
              color: Color(0x33F59500),
              blurRadius: 18,
              offset: Offset(0, 6),
            ),
          ],
        );
      case MButtonVariant.secondary:
        return (
          bg: BaseColor.surfaceAlt,
          fg: BaseColor.inkHi,
          hover: BaseColor.surfaceHi,
          border: BaseColor.borderStrong,
          shadow: const [],
        );
      case MButtonVariant.tertiary:
        return (
          bg: BaseColor.transparent,
          fg: BaseColor.inkHi,
          hover: BaseColor.surfaceAlt,
          border: BaseColor.transparent,
          shadow: const [],
        );
      case MButtonVariant.destructive:
        return (
          bg: BaseColor.danger,
          fg: BaseColor.white,
          hover: const Color(0xFFF25E62),
          border: BaseColor.transparent,
          shadow: const [
            BoxShadow(
              color: Color(0x38E5484D),
              blurRadius: 18,
              offset: Offset(0, 6),
            ),
          ],
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = _sizing();
    final p = _palette();
    final disabled = widget.onPressed == null || widget.loading;

    return MouseRegion(
      cursor: disabled
          ? SystemMouseCursors.forbidden
          : SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: disabled ? null : widget.onPressed,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
          height: s.height,
          width: widget.full ? double.infinity : null,
          padding: EdgeInsets.symmetric(horizontal: s.padX),
          decoration: BoxDecoration(
            color: disabled ? BaseColor.surfaceAlt : (_hover ? p.hover : p.bg),
            border: Border.all(color: p.border, width: 1),
            borderRadius: BorderRadius.circular(s.radius),
            boxShadow: disabled ? const [] : p.shadow,
          ),
          child: Row(
            mainAxisSize: widget.full ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (widget.loading)
                SizedBox(
                  width: 16.w,
                  height: 16.w,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      disabled ? BaseColor.inkDim : p.fg,
                    ),
                  ),
                )
              else if (widget.leading != null)
                IconTheme(
                  data: IconThemeData(
                    color: disabled ? BaseColor.inkDim : p.fg,
                    size: 18,
                  ),
                  child: widget.leading!,
                ),
              if ((widget.loading || widget.leading != null))
                SizedBox(width: s.gap),
              Flexible(
                // A long label shrinks: cutting it off could hide a price.
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    widget.label,
                    style: BaseTypography.button.copyWith(
                      fontSize: s.fontSize,
                      height: s.lineHeight,
                      color: disabled ? BaseColor.inkDim : p.fg,
                    ),
                  ),
                ),
              ),
              if (widget.trailing != null) ...[
                SizedBox(width: s.gap),
                IconTheme(
                  data: IconThemeData(
                    color: disabled ? BaseColor.inkDim : p.fg,
                    size: 18,
                  ),
                  child: widget.trailing!,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
