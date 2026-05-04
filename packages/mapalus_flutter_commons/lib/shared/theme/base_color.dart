import 'package:flutter/material.dart';

/// Mapalus Design System — Color Tokens
///
/// Dark theme palette with warm brown base and restrained orange accent.
/// Derived from: docs/mapalus-elegant-2-2/mapalus-design-system/index.html
class BaseColor {
  BaseColor._();

  // ── Core palette ──────────────────────────────────────────────────────

  /// Main background color — warm dark brown
  static const Color background = Color(0xFF1C1612);

  /// Cards, elevated surfaces, bottom nav
  static const Color surface = Color(0xFF252018);

  /// Primary text color — warm off-white
  static const Color foreground = Color(0xFFE8E3D8);

  /// Secondary text, labels, placeholders
  static const Color muted = Color(0xFF8A8078);

  /// Hairline dividers, card borders
  static const Color border = Color(0xFF3A342C);

  // ── Accent ────────────────────────────────────────────────────────────

  /// Primary actions, active states, CTA buttons
  static const Color accent = Color(0xFFF59500);

  /// 8% opacity accent — for icon backgrounds and subtle highlights
  static const Color accentSubtle = Color(0x14F59500);

  /// 15% opacity accent — for status pills
  static const Color accentPill = Color(0x26F59500);

  // ── Semantic ──────────────────────────────────────────────────────────

  /// Success states, confirmations, active driver
  static const Color success = Color(0xFF3AAF7A);

  /// 15% opacity success — for status pills
  static const Color successPill = Color(0x263AAF7A);

  /// Errors, destructive actions, danger
  static const Color danger = Color(0xFFE85D48);

  // ── Utility ───────────────────────────────────────────────────────────

  static const Color white = Color(0xFFFFFFFF);
  static const Color black = Color(0xFF000000);
  static const Color transparent = Color(0x00000000);

  // ── Muted pill (for "coming soon" style badges) ───────────────────────

  /// 15% opacity muted — for muted status pills
  static const Color mutedPill = Color(0x268A8078);
}
