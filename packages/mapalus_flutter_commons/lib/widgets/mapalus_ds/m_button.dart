import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../shared/shared.dart';
import 'm_loading.dart';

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
          bg: context.colors.brand,
          fg: context.colors.onBrand,
          hover: context.colors.brandHi,
          border: Colors.transparent,
          shadow: [
            BoxShadow(
              color: context.colors.glow,
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
          ],
        );
      case MButtonVariant.secondary:
        return (
          bg: context.colors.surfaceAlt,
          fg: context.colors.inkHi,
          hover: context.colors.surfaceHi,
          border: context.colors.borderStrong,
          shadow: const [],
        );
      case MButtonVariant.tertiary:
        return (
          bg: Colors.transparent,
          fg: context.colors.inkHi,
          hover: context.colors.surfaceAlt,
          border: Colors.transparent,
          shadow: const [],
        );
      case MButtonVariant.destructive:
        return (
          bg: context.colors.danger,
          fg: Colors.white,
          hover: const Color(0xFFF25E62),
          border: Colors.transparent,
          shadow: [
            BoxShadow(
              color: context.colors.danger.withAlpha(0x38),
              blurRadius: 18,
              offset: const Offset(0, 6),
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
            color: disabled
                ? context.colors.surfaceAlt
                : (_hover ? p.hover : p.bg),
            border: Border.all(color: p.border, width: 1),
            borderRadius: BorderRadius.circular(s.radius),
            boxShadow: disabled ? const [] : p.shadow,
          ),
          child: Row(
            mainAxisSize: widget.full ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (widget.loading)
                // Not dimmed like the label: it is what tells that the tap worked.
                MLoading(size: 24.w)
              else if (widget.leading != null)
                IconTheme(
                  data: IconThemeData(
                    color: disabled ? context.colors.inkDim : p.fg,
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
                    style: context.text.button.copyWith(
                      fontSize: s.fontSize,
                      height: s.lineHeight,
                      color: disabled ? context.colors.inkDim : p.fg,
                    ),
                  ),
                ),
              ),
              if (widget.trailing != null) ...[
                SizedBox(width: s.gap),
                IconTheme(
                  data: IconThemeData(
                    color: disabled ? context.colors.inkDim : p.fg,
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
