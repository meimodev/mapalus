import 'package:flutter/material.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

/// Big-screen theme for the super-admin console.
///
/// Per ADR-0007 ("tokens, not component sizing"): this reuses the shared
/// [BaseColor] palette and the Plus Jakarta Sans / Fraunces families, but does
/// NOT reuse `mapalus_ds` widgets or `BaseTypography` — those are calibrated to
/// a 360x800 phone via flutter_screenutil. The console runs without
/// ScreenUtilInit and sizes everything in fixed logical pixels.
abstract final class AdminSpace {
  static const double x1 = 4;
  static const double x2 = 8;
  static const double x3 = 12;
  static const double x4 = 16;
  static const double x5 = 24;
  static const double x6 = 32;
  static const double x8 = 48;
}

abstract final class AdminRadius {
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
}

/// Web type scale in logical px — the screenutil-free counterpart to
/// `BaseTypography`. Same families, desktop-appropriate sizes.
abstract final class AdminType {
  static TextStyle get display => GoogleFonts.fraunces(
    fontSize: 32,
    fontWeight: FontWeight.w300,
    color: BaseColor.inkHi,
    height: 1.1,
  );

  static TextStyle get h1 => GoogleFonts.plusJakartaSans(
    fontSize: 24,
    fontWeight: FontWeight.w700,
    color: BaseColor.inkHi,
  );

  static TextStyle get h2 => GoogleFonts.plusJakartaSans(
    fontSize: 18,
    fontWeight: FontWeight.w600,
    color: BaseColor.inkHi,
  );

  static TextStyle get body => GoogleFonts.plusJakartaSans(
    fontSize: 15,
    fontWeight: FontWeight.w400,
    color: BaseColor.ink,
  );

  static TextStyle get bodyStrong => body.copyWith(fontWeight: FontWeight.w600);

  static TextStyle get small => GoogleFonts.plusJakartaSans(
    fontSize: 13,
    fontWeight: FontWeight.w400,
    color: BaseColor.inkLo,
  );

  static TextStyle get label => GoogleFonts.plusJakartaSans(
    fontSize: 12,
    fontWeight: FontWeight.w600,
    color: BaseColor.inkLo,
    letterSpacing: 0.4,
  );
}

/// Layout breakpoints. The console is big-screen-first; below [compact] the
/// nav rail collapses and content stacks (graceful, not phone-optimized).
abstract final class AdminBreak {
  static const double compact = 900;
  static const double contentMax = 1180;
}

ThemeData buildAdminTheme() {
  final base = ThemeData.dark(useMaterial3: true);
  return base.copyWith(
    scaffoldBackgroundColor: BaseColor.canvas,
    colorScheme: base.colorScheme.copyWith(
      surface: BaseColor.surface,
      primary: BaseColor.brand,
      onPrimary: BaseColor.onBrand,
      error: BaseColor.danger,
    ),
    textTheme: base.textTheme.apply(
      bodyColor: BaseColor.ink,
      displayColor: BaseColor.inkHi,
      fontFamily: GoogleFonts.plusJakartaSans().fontFamily,
    ),
  );
}
