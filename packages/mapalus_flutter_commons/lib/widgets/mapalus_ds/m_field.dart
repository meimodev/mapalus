import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../shared/shared.dart';

/// Mapalus DS — Text field. Maps to `MField` from `components.jsx`.
class MField extends StatefulWidget {
  const MField({
    super.key,
    this.label,
    this.placeholder,
    this.hint,
    this.error,
    this.controller,
    this.initialValue,
    this.onChanged,
    this.obscureText = false,
    this.enabled = true,
    this.multiline = false,
    this.minLines,
    this.maxLines,
    this.keyboardType,
    this.leading,
    this.trailing,
    this.autofocus = false,
    this.textInputAction,
    this.onSubmitted,
    this.inputFormatters,
  });

  final String? label;
  final String? placeholder;
  final String? hint;
  final String? error;
  final TextEditingController? controller;
  final String? initialValue;
  final ValueChanged<String>? onChanged;
  final bool obscureText;
  final bool enabled;
  final bool multiline;
  final int? minLines;
  final int? maxLines;
  final TextInputType? keyboardType;
  final Widget? leading;
  final Widget? trailing;
  final bool autofocus;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final List<TextInputFormatter>? inputFormatters;

  @override
  State<MField> createState() => _MFieldState();
}

class _MFieldState extends State<MField> {
  late final FocusNode _focus = FocusNode()..addListener(_onFocus);
  bool _focused = false;

  void _onFocus() => setState(() => _focused = _focus.hasFocus);

  @override
  void dispose() {
    _focus
      ..removeListener(_onFocus)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasError = widget.error != null && widget.error!.isNotEmpty;
    final borderColor = hasError
        ? context.colors.danger
        : _focused
        ? context.colors.brandInk
        : context.colors.fieldBorder;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.label != null) ...[
          Text(
            widget.label!,
            style: context.text.bodyStrong.copyWith(
              fontSize: 13.sp,
              height: 16 / 13,
              color: context.colors.ink,
            ),
          ),
          SizedBox(height: 6.h),
        ],
        AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
          padding: EdgeInsets.symmetric(horizontal: 14.w),
          constraints: BoxConstraints(
            minHeight: widget.multiline ? 96.h : 48.h,
          ),
          decoration: BoxDecoration(
            color: widget.enabled
                ? context.colors.canvas
                : context.colors.surface,
            border: Border.all(color: borderColor, width: 1.5),
            borderRadius: BorderRadius.circular(12.r),
            boxShadow: _focused && !hasError
                ? [
                    BoxShadow(
                      color: context.colors.brandRing,
                      blurRadius: 0,
                      spreadRadius: 4,
                    ),
                  ]
                : const [],
          ),
          child: Row(
            crossAxisAlignment: widget.multiline
                ? CrossAxisAlignment.start
                : CrossAxisAlignment.center,
            children: [
              if (widget.leading != null) ...[
                Padding(
                  padding: EdgeInsets.only(
                    top: widget.multiline ? 14.h : 0,
                    right: 10.w,
                  ),
                  child: IconTheme(
                    data: IconThemeData(color: context.colors.inkLo, size: 18),
                    child: widget.leading!,
                  ),
                ),
              ],
              Expanded(
                child: TextField(
                  controller: widget.controller,
                  focusNode: _focus,
                  enabled: widget.enabled,
                  obscureText: widget.obscureText,
                  autofocus: widget.autofocus,
                  keyboardType:
                      widget.keyboardType ??
                      (widget.multiline
                          ? TextInputType.multiline
                          : TextInputType.text),
                  textInputAction: widget.textInputAction,
                  inputFormatters: widget.inputFormatters,
                  onChanged: widget.onChanged,
                  onSubmitted: widget.onSubmitted,
                  minLines: widget.multiline ? (widget.minLines ?? 3) : 1,
                  maxLines: widget.multiline ? (widget.maxLines ?? 6) : 1,
                  cursorColor: context.colors.brandInk,
                  style: context.text.bodyLg.copyWith(
                    fontSize: 15.sp,
                    height: 22 / 15,
                    color: context.colors.inkHi,
                  ),
                  decoration: InputDecoration(
                    isCollapsed: true,
                    contentPadding: EdgeInsets.symmetric(
                      vertical: widget.multiline ? 12.h : 14.h,
                    ),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    errorBorder: InputBorder.none,
                    disabledBorder: InputBorder.none,
                    hintText: widget.placeholder,
                    hintStyle: context.text.body.copyWith(
                      color: context.colors.inkLo,
                      fontSize: 15.sp,
                    ),
                    filled: false,
                  ),
                ),
              ),
              if (widget.trailing != null) ...[
                Padding(
                  padding: EdgeInsets.only(
                    top: widget.multiline ? 14.h : 0,
                    left: 10.w,
                  ),
                  child: IconTheme(
                    data: IconThemeData(color: context.colors.inkLo, size: 18),
                    child: widget.trailing!,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (widget.hint != null || hasError) ...[
          SizedBox(height: 6.h),
          Text(
            hasError ? widget.error! : widget.hint!,
            style: context.text.caption.copyWith(
              color: hasError ? context.colors.danger : context.colors.inkLo,
            ),
          ),
        ],
      ],
    );
  }
}
