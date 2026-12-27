import 'package:flutter/material.dart';

import 'app_text.dart';

/// Mapalus Design System — Color Tokens
///
/// Read them through the context, so that a screen follows the mode: `context.colors.surface`.
class AppColors extends ThemeExtension<AppColors> {
  AppColors._({
    required this.brightness,
    required this.canvas,
    required this.surface,
    required this.surfaceAlt,
    required this.surfaceHi,
    required this.border,
    required this.borderStrong,
    required this.overlay,
    required this.inkHi,
    required this.ink,
    required this.inkLo,
    required this.inkDim,
    required this.success,
    required this.warning,
    required this.danger,
    required this.info,
    required this.brandInk,
    required this.sheet,
    required this.paper,
    required this.shadow,
    required this.glow,
  });

  /// Warm charcoal canvas, amber accent.
  static final dark = AppColors._(
    brightness: Brightness.dark,
    canvas: const Color(0xFF1A1B1F),
    surface: const Color(0xFF2C2E33),
    surfaceAlt: const Color(0xFF34363C),
    surfaceHi: const Color(0xFF3D4046),
    border: const Color(0xFF3A3D44),
    borderStrong: const Color(0xFF4A4E57),
    overlay: const Color(0x8C000000), // 55%
    inkHi: const Color(0xFFF5F2EC),
    ink: const Color(0xFFD7D3CB),
    inkLo: const Color(0xFF9A968D),
    inkDim: const Color(0xFF6A675F),
    success: const Color(0xFF46C28C),
    warning: const Color(0xFFF0B429),
    danger: const Color(0xFFE5484D),
    info: const Color(0xFF7AA2F7),
    brandInk: const Color(0xFFF59500),
    sheet: const Color(0xFF34363C),
    paper: const Color(0xFFF5F2EC),
    shadow: const Color(0x66000000), // 40%
    glow: const Color(0x33F59500), // 20%
  );

  /// Off-white canvas under white cards, and the same amber.
  static final light = AppColors._(
    brightness: Brightness.light,
    canvas: const Color(0xFFF4F4F2),
    surface: const Color(0xFFFFFFFF),
    surfaceAlt: const Color(0xFFECECE9),
    surfaceHi: const Color(0xFFE2E2DE),
    border: const Color(0xFFDDDCD7),
    borderStrong: const Color(0xFF8F8C84),
    overlay: const Color(0x66000000), // 40%
    inkHi: const Color(0xFF1C1B19),
    ink: const Color(0xFF45433E),
    inkLo: const Color(0xFF65625B),
    inkDim: const Color(0xFF8F8C84),
    success: const Color(0xFF0F6843),
    warning: const Color(0xFF7D5700),
    danger: const Color(0xFFB3242A),
    info: const Color(0xFF2C57B8),
    brandInk: const Color(0xFF8F5200),
    sheet: const Color(0xFFFFFFFF),
    paper: const Color(0xFFFFFFFF),
    shadow: const Color(0x1F1C1B19), // 12%
    glow: const Color(0x298F5200), // 16%
  );

  final Brightness brightness;
  bool get _isLight => brightness == Brightness.light;

  // ── Canvas (most-recessed → most-elevated) ──────────────────────────
  final Color canvas;
  final Color surface;
  final Color surfaceAlt;
  final Color surfaceHi;

  /// Dialogs and bottom sheets.
  final Color sheet;

  /// The order slip, and the text on it: paper in every mode.
  final Color paper;
  final Color onPaper = const Color(0xFF1A1B1F);

  // ── Lines & dividers ────────────────────────────────────────────────
  final Color border;
  final Color borderStrong;
  final Color overlay;

  /// Around a field to type in. Light cards and fields are the same white, so it needs more there.
  Color get fieldBorder => _isLight ? borderStrong : border;

  /// Holds the place of what is loading. White would not show on the light canvas.
  Color get skeleton => _isLight ? surfaceAlt : surface;

  /// Under a raised card, and under something amber.
  final Color shadow;
  final Color glow;

  // ── Ink (text) ──────────────────────────────────────────────────────
  final Color inkHi;
  final Color ink;
  final Color inkLo;

  /// Disabled text only: too faint for anything that must be read.
  final Color inkDim;

  // ── Brand ───────────────────────────────────────────────────────────
  /// Amber for anything that is not a fill: text, icons, switches, focus borders, dots.
  final Color brandInk;

  /// Fills only, the same in every mode. As text it is far too faint on white.
  final Color brand = const Color(0xFFF59500);
  final Color brandHi = const Color(0xFFFFAD33);
  final Color brandLo = const Color(0xFFC77700);
  final Color brandSoft = const Color(0x24F59500); // 14%
  final Color brandRing = const Color(0x52F59500); // 32%
  final Color onBrand = const Color(0xFF1A1206);

  // ── Semantic ────────────────────────────────────────────────────────
  final Color success;
  final Color warning;
  final Color danger;
  final Color info;

  /// The tint behind text or an icon of the same color.
  late final Color successSoft = _soft(success);
  late final Color warningSoft = _soft(warning);
  late final Color dangerSoft = _soft(danger);
  late final Color infoSoft = _soft(info);

  Color _soft(Color color) =>
      color.withAlpha(_isLight ? 0x1F : 0x24); // 12%, 14%

  /// The text styles, in these colors.
  late final AppText text = AppText(this);

  @override
  AppColors copyWith() => this;

  /// Switches at once: the two modes have nothing worth showing in between.
  @override
  AppColors lerp(AppColors? other, double t) =>
      t < 0.5 || other == null ? this : other;
}

extension AppTheme on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>()!;
  AppText get text => colors.text;
}
