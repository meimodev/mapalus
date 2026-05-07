import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';

import 'theme.dart';

/// Mapalus Design System — Typography
///
/// Display: Fraunces (editorial serif, weight 300 for elegance).
/// Text:    Plus Jakarta Sans (Indonesian-made, geometric humanist).
/// Source of truth: `mapalus-revamp/project/tokens.jsx`.
class BaseTypography {
  BaseTypography._();

  /// Sans-serif (text, buttons, labels).
  static String get fontFamily => GoogleFonts.plusJakartaSans().fontFamily!;

  /// Serif (display, hero greetings, hero numbers).
  static String get serifFontFamily => GoogleFonts.fraunces().fontFamily!;

  // ── Display ─────────────────────────────────────────────────────────
  /// 36/40 · w300 · ls -1.2 — hero greetings, onboarding, big titles.
  static TextStyle displayLg = GoogleFonts.fraunces(
    fontSize: 36.sp,
    fontWeight: FontWeight.w300,
    color: BaseColor.inkHi,
    height: 40 / 36,
    letterSpacing: -1.2,
  );

  /// 28/32 · w300 · ls -0.8 — section heroes, login titles.
  static TextStyle displayMd = GoogleFonts.fraunces(
    fontSize: 28.sp,
    fontWeight: FontWeight.w300,
    color: BaseColor.inkHi,
    height: 32 / 28,
    letterSpacing: -0.8,
  );

  /// Legacy alias used by older screens. Mapped to [displayMd].
  static TextStyle display = displayMd;

  // ── Headings (sans) ─────────────────────────────────────────────────
  /// 24/30 · w700 · ls -0.4
  static TextStyle h1 = GoogleFonts.plusJakartaSans(
    fontSize: 24.sp,
    fontWeight: FontWeight.w700,
    color: BaseColor.inkHi,
    height: 30 / 24,
    letterSpacing: -0.4,
  );

  /// 20/26 · w600 · ls -0.2
  static TextStyle h2 = GoogleFonts.plusJakartaSans(
    fontSize: 20.sp,
    fontWeight: FontWeight.w600,
    color: BaseColor.inkHi,
    height: 26 / 20,
    letterSpacing: -0.2,
  );

  /// 17/22 · w600 · ls -0.1 — section titles, app bar titles.
  static TextStyle h3 = GoogleFonts.plusJakartaSans(
    fontSize: 17.sp,
    fontWeight: FontWeight.w600,
    color: BaseColor.inkHi,
    height: 22 / 17,
    letterSpacing: -0.1,
  );

  /// Legacy alias.
  static TextStyle heading = h3;

  // ── Body (sans) ─────────────────────────────────────────────────────
  /// 16/24 — body large.
  static TextStyle bodyLg = GoogleFonts.plusJakartaSans(
    fontSize: 16.sp,
    fontWeight: FontWeight.w400,
    color: BaseColor.inkHi,
    height: 24 / 16,
  );

  /// 14/20 — default body.
  static TextStyle body = GoogleFonts.plusJakartaSans(
    fontSize: 14.sp,
    fontWeight: FontWeight.w400,
    color: BaseColor.inkHi,
    height: 20 / 14,
  );

  /// 14/20 · w600 — emphasised body row titles.
  static TextStyle bodyStrong = GoogleFonts.plusJakartaSans(
    fontSize: 14.sp,
    fontWeight: FontWeight.w600,
    color: BaseColor.inkHi,
    height: 20 / 14,
  );

  /// 15/20 · w500 — list row titles, card titles.
  static TextStyle bodyMedium = GoogleFonts.plusJakartaSans(
    fontSize: 15.sp,
    fontWeight: FontWeight.w500,
    color: BaseColor.inkHi,
    height: 20 / 15,
  );

  // ── Caption / overline / small ──────────────────────────────────────
  /// 12/16 · w500 · ls 0.1 — captions, meta rows.
  static TextStyle caption = GoogleFonts.plusJakartaSans(
    fontSize: 12.sp,
    fontWeight: FontWeight.w500,
    color: BaseColor.inkLo,
    height: 16 / 12,
    letterSpacing: 0.1,
  );

  /// 12/16 · w400 muted — timestamps, subtitles.
  static TextStyle small = GoogleFonts.plusJakartaSans(
    fontSize: 12.sp,
    fontWeight: FontWeight.w400,
    color: BaseColor.inkLo,
    height: 16 / 12,
  );

  /// 11/14 · w600 · uppercase · ls 1.2 — section labels.
  static TextStyle overline = GoogleFonts.plusJakartaSans(
    fontSize: 11.sp,
    fontWeight: FontWeight.w600,
    color: BaseColor.inkLo,
    height: 14 / 11,
    letterSpacing: 1.2,
  );

  /// Legacy label alias (acts like overline).
  static TextStyle label = overline;

  // ── Button ──────────────────────────────────────────────────────────
  /// 15/20 · w600 · ls -0.1 — button labels.
  static TextStyle button = GoogleFonts.plusJakartaSans(
    fontSize: 15.sp,
    fontWeight: FontWeight.w600,
    color: BaseColor.inkHi,
    height: 20 / 15,
    letterSpacing: -0.1,
  );

  // ── Tab ─────────────────────────────────────────────────────────────
  /// 11/14 · w500 — bottom tab labels.
  static TextStyle tab = GoogleFonts.plusJakartaSans(
    fontSize: 11.sp,
    fontWeight: FontWeight.w500,
    color: BaseColor.inkLo,
    height: 14 / 11,
  );

  // ── Mono — used for tabular figures (prices) ────────────────────────
  static TextStyle mono = GoogleFonts.plusJakartaSans(
    fontSize: 12.sp,
    fontWeight: FontWeight.w500,
    color: BaseColor.inkLo,
    fontFeatures: const [FontFeature.tabularFigures()],
  );
}
