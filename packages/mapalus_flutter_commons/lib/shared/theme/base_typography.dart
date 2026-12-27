import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';

import 'theme.dart';

/// Mapalus Design System — Typography
///
/// Display: Gabarito SemiBold — titles, the greeting, dish and shop names, balance and earnings.
/// Text:    Figtree Regular, Medium and SemiBold — everything else.
/// Only these four files are bundled. For another weight use `.w400`, `.w500` or `.w600`:
/// `copyWith(fontWeight:)` keeps the same file and draws a fake bold.
class BaseTypography {
  BaseTypography._();

  // ── Display ─────────────────────────────────────────────────────────
  /// 36/40 · w600 · ls -0.5 — hero greetings, onboarding, big titles.
  static TextStyle displayLg = GoogleFonts.gabarito(
    fontSize: 36.sp,
    fontWeight: FontWeight.w600,
    color: BaseColor.inkHi,
    height: 40 / 36,
    letterSpacing: -0.5,
  );

  /// 28/32 · w600 · ls -0.4 — section heroes, login titles.
  static TextStyle displayMd = GoogleFonts.gabarito(
    fontSize: 28.sp,
    fontWeight: FontWeight.w600,
    color: BaseColor.inkHi,
    height: 32 / 28,
    letterSpacing: -0.4,
  );

  /// Legacy alias used by older screens. Mapped to [displayMd].
  static TextStyle display = displayMd;

  // ── Headings ─────────────────────────────────────────────────
  /// 24/30 · w600 · ls -0.4
  static TextStyle h1 = GoogleFonts.figtree(
    fontSize: 24.sp,
    fontWeight: FontWeight.w600,
    color: BaseColor.inkHi,
    height: 30 / 24,
    letterSpacing: -0.4,
  );

  /// 20/26 · w600 · ls -0.2
  static TextStyle h2 = GoogleFonts.figtree(
    fontSize: 20.sp,
    fontWeight: FontWeight.w600,
    color: BaseColor.inkHi,
    height: 26 / 20,
    letterSpacing: -0.2,
  );

  /// 17/22 · w600 · ls -0.1 — section titles, app bar titles.
  static TextStyle h3 = GoogleFonts.figtree(
    fontSize: 17.sp,
    fontWeight: FontWeight.w600,
    color: BaseColor.inkHi,
    height: 22 / 17,
    letterSpacing: -0.1,
  );

  /// Legacy alias.
  static TextStyle heading = h3;

  // ── Body ─────────────────────────────────────────────────────
  /// 16/24 — body large.
  static TextStyle bodyLg = GoogleFonts.figtree(
    fontSize: 16.sp,
    fontWeight: FontWeight.w400,
    color: BaseColor.inkHi,
    height: 24 / 16,
  );

  /// 14/20 — default body.
  static TextStyle body = GoogleFonts.figtree(
    fontSize: 14.sp,
    fontWeight: FontWeight.w400,
    color: BaseColor.inkHi,
    height: 20 / 14,
  );

  /// 14/20 · w600 — emphasised body row titles.
  static TextStyle bodyStrong = GoogleFonts.figtree(
    fontSize: 14.sp,
    fontWeight: FontWeight.w600,
    color: BaseColor.inkHi,
    height: 20 / 14,
  );

  /// 15/20 · w500 — list row titles, card titles.
  static TextStyle bodyMedium = GoogleFonts.figtree(
    fontSize: 15.sp,
    fontWeight: FontWeight.w500,
    color: BaseColor.inkHi,
    height: 20 / 15,
  );

  // ── Caption / overline / small ──────────────────────────────────────
  /// 12/16 · w500 · ls 0.1 — captions, meta rows.
  static TextStyle caption = GoogleFonts.figtree(
    fontSize: 12.sp,
    fontWeight: FontWeight.w500,
    color: BaseColor.inkLo,
    height: 16 / 12,
    letterSpacing: 0.1,
  );

  /// 12/16 · w400 muted — timestamps, subtitles.
  static TextStyle small = GoogleFonts.figtree(
    fontSize: 12.sp,
    fontWeight: FontWeight.w400,
    color: BaseColor.inkLo,
    height: 16 / 12,
  );

  /// 11/14 · w600 · uppercase · ls 1.2 — section labels.
  static TextStyle overline = GoogleFonts.figtree(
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
  static TextStyle button = GoogleFonts.figtree(
    fontSize: 15.sp,
    fontWeight: FontWeight.w600,
    color: BaseColor.inkHi,
    height: 20 / 15,
    letterSpacing: -0.1,
  );

  // ── Tab ─────────────────────────────────────────────────────────────
  /// 11/14 · w500 — bottom tab labels.
  static TextStyle tab = GoogleFonts.figtree(
    fontSize: 11.sp,
    fontWeight: FontWeight.w500,
    color: BaseColor.inkLo,
    height: 14 / 11,
  );

  // ── Mono — used for tabular figures (prices) ────────────────────────
  static TextStyle mono = GoogleFonts.figtree(
    fontSize: 12.sp,
    fontWeight: FontWeight.w500,
    color: BaseColor.inkLo,
    fontFeatures: const [FontFeature.tabularFigures()],
  );
}
