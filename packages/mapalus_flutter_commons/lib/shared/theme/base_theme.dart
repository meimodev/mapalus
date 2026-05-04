import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';

import 'theme.dart';

/// Mapalus Design System — ThemeData
///
/// Dark warm-brown theme with restrained orange accent.
final ThemeData appThemeData = ThemeData.dark().copyWith(
  primaryColor: BaseColor.accent,
  scaffoldBackgroundColor: BaseColor.background,
  canvasColor: BaseColor.surface,
  cardColor: BaseColor.surface,
  dividerColor: BaseColor.border,
  colorScheme: const ColorScheme.dark(
    primary: BaseColor.accent,
    secondary: BaseColor.accent,
    surface: BaseColor.surface,
    error: BaseColor.danger,
    onPrimary: BaseColor.background,
    onSecondary: BaseColor.background,
    onSurface: BaseColor.foreground,
    onError: BaseColor.white,
    outline: BaseColor.border,
  ),
  appBarTheme: AppBarTheme(
    backgroundColor: BaseColor.background,
    foregroundColor: BaseColor.foreground,
    elevation: 0,
    titleTextStyle: BaseTypography.heading,
  ),
  bottomNavigationBarTheme: const BottomNavigationBarThemeData(
    backgroundColor: BaseColor.surface,
    selectedItemColor: BaseColor.accent,
    unselectedItemColor: BaseColor.muted,
    type: BottomNavigationBarType.fixed,
  ),
  navigationBarTheme: NavigationBarThemeData(
    backgroundColor: BaseColor.surface,
    indicatorColor: BaseColor.accentSubtle,
    labelTextStyle: WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.selected)) {
        return BaseTypography.tab.copyWith(color: BaseColor.accent);
      }
      return BaseTypography.tab;
    }),
    iconTheme: WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.selected)) {
        return const IconThemeData(color: BaseColor.accent, size: 20);
      }
      return const IconThemeData(color: BaseColor.muted, size: 20);
    }),
  ),
  cardTheme: CardThemeData(
    color: BaseColor.surface,
    elevation: 0,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12.r),
      side: const BorderSide(color: BaseColor.border),
    ),
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: BaseColor.surface,
    labelStyle: BaseTypography.body,
    hintStyle: BaseTypography.body.copyWith(color: BaseColor.muted),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12.r),
      borderSide: const BorderSide(color: BaseColor.border),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12.r),
      borderSide: const BorderSide(color: BaseColor.border),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12.r),
      borderSide: const BorderSide(color: BaseColor.accent),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12.r),
      borderSide: const BorderSide(color: BaseColor.danger),
    ),
    contentPadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
  ),
  snackBarTheme: SnackBarThemeData(
    backgroundColor: BaseColor.surface,
    contentTextStyle: BaseTypography.body,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
    behavior: SnackBarBehavior.floating,
  ),
  textTheme: GoogleFonts.interTextTheme(ThemeData.dark().textTheme).copyWith(
    displayLarge: BaseTypography.display,
    headlineMedium: BaseTypography.heading,
    bodyLarge: BaseTypography.body,
    bodyMedium: BaseTypography.body,
    bodySmall: BaseTypography.small,
    labelSmall: BaseTypography.label,
  ),
);
