import 'package:flutter/material.dart';

/// Mapalus Design System — Color Tokens
///
/// Dark-only mobile palette. Warm charcoal canvas + amber accent.
/// Source of truth: `mapalus-revamp/project/tokens.jsx` (screens.html bundle).
class BaseColor {
  BaseColor._();

  // ── Canvas (most-recessed → most-elevated) ──────────────────────────
  static const Color canvas = Color(0xFF1A1B1F);
  static const Color surface = Color(0xFF2C2E33);
  static const Color surfaceAlt = Color(0xFF34363C);
  static const Color surfaceHi = Color(0xFF3D4046);

  /// Page/scaffold background. Alias of [canvas].
  static const Color background = canvas;

  // ── Lines & dividers ────────────────────────────────────────────────
  static const Color border = Color(0xFF3A3D44);
  static const Color borderStrong = Color(0xFF4A4E57);
  static const Color overlay = Color(0x8C000000); // rgba(0,0,0,0.55)

  // ── Ink (text) ──────────────────────────────────────────────────────
  static const Color inkHi = Color(0xFFF5F2EC);
  static const Color ink = Color(0xFFD7D3CB);
  static const Color inkLo = Color(0xFF9A968D);
  static const Color inkDim = Color(0xFF6A675F);

  /// Primary text. Alias of [inkHi].
  static const Color foreground = inkHi;

  /// Secondary/muted text. Alias of [inkLo].
  static const Color muted = inkLo;

  // ── Brand ───────────────────────────────────────────────────────────
  static const Color brand = Color(0xFFF59500);
  static const Color brandHi = Color(0xFFFFAD33);
  static const Color brandLo = Color(0xFFC77700);
  static const Color brandSoft = Color(0x24F59500); // ~14% alpha
  static const Color brandRing = Color(0x52F59500); // ~32% alpha
  static const Color onBrand = Color(0xFF1A1206);

  /// Primary action. Alias of [brand].
  static const Color accent = brand;
  static const Color accentSubtle = brandSoft;
  static const Color accentPill = brandSoft;

  // ── Semantic ────────────────────────────────────────────────────────
  static const Color success = Color(0xFF46C28C);
  static const Color successSoft = Color(0x2446C28C);
  static const Color successPill = successSoft;

  static const Color warning = Color(0xFFF0B429);
  static const Color warningSoft = Color(0x24F0B429);

  static const Color danger = Color(0xFFE5484D);
  static const Color dangerSoft = Color(0x24E5484D);

  static const Color info = Color(0xFF7AA2F7);
  static const Color infoSoft = Color(0x247AA2F7);

  static const Color mutedPill = Color(0x269A968D);

  // ── Utility ─────────────────────────────────────────────────────────
  static const Color white = Color(0xFFFFFFFF);
  static const Color black = Color(0xFF000000);
  static const Color transparent = Color(0x00000000);
}
