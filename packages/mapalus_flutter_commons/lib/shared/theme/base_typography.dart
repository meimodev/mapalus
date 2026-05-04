import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';

import 'theme.dart';

/// Mapalus Design System — Typography
///
/// Clean sans-serif body (Inter) with serif display for hierarchy.
/// Derived from: docs/mapalus-elegant-2-2/mapalus-design-system/index.html
class BaseTypography {
  BaseTypography._();

  /// Sans-serif font family for body text, buttons, labels
  static String get fontFamily => GoogleFonts.inter().fontFamily!;

  /// Serif font family for display/hero headings
  static String get serifFontFamily => 'Georgia';

  // ── Display / H1 ─────────────────────────────────────────────────────
  /// 26px, bold, serif — user names, hero text
  static TextStyle display = TextStyle(
    fontFamily: serifFontFamily,
    fontSize: 26.sp,
    fontWeight: FontWeight.w700,
    color: BaseColor.foreground,
    height: 1.15,
  );

  // ── Heading / H2 ─────────────────────────────────────────────────────
  /// 17px, semi-bold, sans — section titles
  static TextStyle heading = GoogleFonts.inter(
    fontSize: 17.sp,
    fontWeight: FontWeight.w600,
    color: BaseColor.foreground,
    height: 1.4,
  );

  // ── Body ──────────────────────────────────────────────────────────────
  /// 14px, regular, sans — standard readable text
  static TextStyle body = GoogleFonts.inter(
    fontSize: 14.sp,
    fontWeight: FontWeight.w400,
    color: BaseColor.foreground,
    height: 1.5,
  );

  // ── Body Medium ───────────────────────────────────────────────────────
  /// 15px, medium, sans — row titles, card titles
  static TextStyle bodyMedium = GoogleFonts.inter(
    fontSize: 15.sp,
    fontWeight: FontWeight.w500,
    color: BaseColor.foreground,
  );

  // ── Small / Caption ───────────────────────────────────────────────────
  /// 12px, regular, sans — timestamps, subtitles
  static TextStyle small = GoogleFonts.inter(
    fontSize: 12.sp,
    fontWeight: FontWeight.w400,
    color: BaseColor.muted,
  );

  // ── Label ─────────────────────────────────────────────────────────────
  /// 11px, medium, sans, uppercase — section labels
  static TextStyle label = GoogleFonts.inter(
    fontSize: 11.sp,
    fontWeight: FontWeight.w500,
    color: BaseColor.muted,
    letterSpacing: 0.06 * 11,
  );

  // ── Button ────────────────────────────────────────────────────────────
  /// 15px, semi-bold, sans — button text
  static TextStyle button = GoogleFonts.inter(
    fontSize: 15.sp,
    fontWeight: FontWeight.w600,
    color: BaseColor.foreground,
  );

  // ── Tab ───────────────────────────────────────────────────────────────
  /// 10px, medium, sans — bottom tab labels
  static TextStyle tab = GoogleFonts.inter(
    fontSize: 10.sp,
    fontWeight: FontWeight.w500,
    color: BaseColor.muted,
  );

  // ── Mono ──────────────────────────────────────────────────────────────
  /// 12px, regular — for prices, numeric tabular data
  static TextStyle mono = GoogleFonts.inter(
    fontSize: 12.sp,
    fontWeight: FontWeight.w400,
    color: BaseColor.muted,
    fontFeatures: const [FontFeature.tabularFigures()],
  );
}
