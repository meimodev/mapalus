import 'package:flutter/material.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

/// Big-screen theme for the super-admin console.
///
/// Per ADR-0007 ("tokens, not component sizing"): this reuses the shared
/// [AppColors] palette and the Gabarito / Figtree families, but does
/// NOT reuse `mapalus_ds` widgets or [AppText] — those are calibrated to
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
/// [AppText]. Same families, desktop-appropriate sizes.
class AdminText {
  const AdminText(this._colors);

  final AppColors _colors;

  TextStyle get display => GoogleFonts.gabarito(
    fontSize: 32,
    fontWeight: FontWeight.w600,
    color: _colors.inkHi,
    height: 1.1,
  );

  TextStyle get h1 => GoogleFonts.figtree(
    fontSize: 24,
    fontWeight: FontWeight.w600,
    color: _colors.inkHi,
  );

  TextStyle get h2 => GoogleFonts.figtree(
    fontSize: 18,
    fontWeight: FontWeight.w600,
    color: _colors.inkHi,
  );

  TextStyle get body => GoogleFonts.figtree(
    fontSize: 15,
    fontWeight: FontWeight.w400,
    color: _colors.ink,
  );

  TextStyle get bodyStrong => body.w600;

  TextStyle get small => GoogleFonts.figtree(
    fontSize: 13,
    fontWeight: FontWeight.w400,
    color: _colors.inkLo,
  );

  TextStyle get label => GoogleFonts.figtree(
    fontSize: 12,
    fontWeight: FontWeight.w600,
    color: _colors.inkLo,
    letterSpacing: 0.4,
  );
}

extension AdminTheme on BuildContext {
  AdminText get adminText => AdminText(colors);
}

/// Layout breakpoints. The console is big-screen-first; below [compact] the
/// nav rail collapses and content stacks (graceful, not phone-optimized).
abstract final class AdminBreak {
  static const double compact = 900;
  static const double contentMax = 1180;
}

final ThemeData adminDarkTheme = _theme(AppColors.dark);
final ThemeData adminLightTheme = _theme(AppColors.light);

ThemeData _theme(AppColors c) {
  final light = c.brightness == Brightness.light;
  final base = light ? ThemeData.light() : ThemeData.dark();
  return base.copyWith(
    extensions: [c],
    scaffoldBackgroundColor: c.canvas,
    // Every color that a Material widget here reads; its own defaults are violet.
    colorScheme: base.colorScheme.copyWith(
      primary: c.brand,
      onPrimary: c.onBrand,
      surface: c.surface,
      onSurface: c.inkHi,
      onSurfaceVariant: c.inkLo,
      surfaceContainer: c.sheet,
      surfaceContainerHighest: c.surfaceHi,
      outline: c.inkLo,
      error: c.danger,
      inverseSurface: c.inkHi,
      onInverseSurface: c.canvas,
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: c.brandInk),
    ),
    textTheme: GoogleFonts.figtreeTextTheme(
      base.textTheme,
    ).apply(bodyColor: c.ink, displayColor: c.inkHi),
  );
}
