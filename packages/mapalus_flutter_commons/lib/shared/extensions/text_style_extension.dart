import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../theme/theme.dart';

/// Mapalus Design System — TextStyle Extensions
///
/// Simplified semantic extensions only. No more 80+ color shade helpers.
extension XTextStyle on TextStyle {
  // ── Color extensions ──────────────────────────────────────────────────

  TextStyle get toForeground => copyWith(color: BaseColor.foreground);
  TextStyle get toMuted => copyWith(color: BaseColor.muted);
  TextStyle get toAccent => copyWith(color: BaseColor.accent);
  TextStyle get toSuccess => copyWith(color: BaseColor.success);
  TextStyle get toDanger => copyWith(color: BaseColor.danger);
  TextStyle get toWhite => copyWith(color: BaseColor.white);
  TextStyle get toBlack => copyWith(color: BaseColor.black);
  TextStyle get toBackground => copyWith(color: BaseColor.background);
  TextStyle get toSurface => copyWith(color: BaseColor.surface);

  /// Apply any color
  TextStyle withColor(Color color) => copyWith(color: color);

  // ── Weight extensions ─────────────────────────────────────────────────

  TextStyle get w400 => copyWith(fontWeight: FontWeight.w400);
  TextStyle get w500 => copyWith(fontWeight: FontWeight.w500);
  TextStyle get w600 => copyWith(fontWeight: FontWeight.w600);
  TextStyle get w700 => copyWith(fontWeight: FontWeight.w700);
  TextStyle get bold => copyWith(fontWeight: FontWeight.bold);
  TextStyle get toRegular => copyWith(fontWeight: FontWeight.w400);

  // ── Style extensions ──────────────────────────────────────────────────

  TextStyle get italic => copyWith(fontStyle: FontStyle.italic);
  TextStyle get underline => copyWith(decoration: TextDecoration.underline);
  TextStyle get lineThrough => copyWith(decoration: TextDecoration.lineThrough);

  // ── Size extensions ───────────────────────────────────────────────────

  TextStyle fontSizeCustom(double size) => copyWith(fontSize: size.sp);
  TextStyle customHeight(double value) => copyWith(height: value);
  TextStyle customSpacing(double value) => copyWith(letterSpacing: value);

  // ── Uppercase ─────────────────────────────────────────────────────────

  /// Useful for label styling in combination with BaseTypography.label
  TextStyle get uppercase => this; // text transform is handled at widget level
}
