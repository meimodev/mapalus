import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';

import 'theme.dart';

/// Mapalus Design System — Global ThemeData.
///
/// Dark-only. Warm charcoal canvas, surface ramp, brand amber.
final ThemeData appThemeData = ThemeData.dark().copyWith(
  brightness: Brightness.dark,
  primaryColor: BaseColor.brand,
  scaffoldBackgroundColor: BaseColor.canvas,
  canvasColor: BaseColor.canvas,
  cardColor: BaseColor.surface,
  dividerColor: BaseColor.border,
  splashColor: BaseColor.brandSoft,
  highlightColor: BaseColor.brandSoft,
  hoverColor: BaseColor.surfaceHi,
  focusColor: BaseColor.brandRing,
  colorScheme: const ColorScheme.dark(
    brightness: Brightness.dark,
    primary: BaseColor.brand,
    onPrimary: BaseColor.onBrand,
    secondary: BaseColor.brand,
    onSecondary: BaseColor.onBrand,
    surface: BaseColor.surface,
    onSurface: BaseColor.inkHi,
    surfaceContainerHighest: BaseColor.surfaceHi,
    surfaceContainerHigh: BaseColor.surfaceAlt,
    surfaceContainer: BaseColor.surface,
    surfaceContainerLow: BaseColor.canvas,
    surfaceContainerLowest: BaseColor.canvas,
    error: BaseColor.danger,
    onError: BaseColor.white,
    outline: BaseColor.border,
    outlineVariant: BaseColor.borderStrong,
    shadow: BaseColor.black,
  ),
  appBarTheme: AppBarTheme(
    backgroundColor: BaseColor.canvas,
    surfaceTintColor: BaseColor.canvas,
    foregroundColor: BaseColor.inkHi,
    elevation: 0,
    scrolledUnderElevation: 0,
    centerTitle: false,
    titleTextStyle: BaseTypography.h3,
    iconTheme: const IconThemeData(color: BaseColor.inkHi, size: 22),
    systemOverlayStyle: const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
      systemNavigationBarColor: BaseColor.canvas,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  ),
  bottomNavigationBarTheme: const BottomNavigationBarThemeData(
    backgroundColor: BaseColor.surface,
    selectedItemColor: BaseColor.brand,
    unselectedItemColor: BaseColor.inkLo,
    type: BottomNavigationBarType.fixed,
    showSelectedLabels: true,
    showUnselectedLabels: true,
    elevation: 0,
  ),
  navigationBarTheme: NavigationBarThemeData(
    backgroundColor: BaseColor.surface,
    indicatorColor: BaseColor.brandSoft,
    surfaceTintColor: BaseColor.surface,
    elevation: 0,
    height: 64,
    labelTextStyle: WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.selected)) {
        return BaseTypography.tab.copyWith(color: BaseColor.brand);
      }
      return BaseTypography.tab;
    }),
    iconTheme: WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.selected)) {
        return const IconThemeData(color: BaseColor.brand, size: 22);
      }
      return const IconThemeData(color: BaseColor.inkLo, size: 22);
    }),
  ),
  cardTheme: CardThemeData(
    color: BaseColor.surface,
    surfaceTintColor: BaseColor.surface,
    elevation: 0,
    margin: EdgeInsets.zero,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16.r),
      side: const BorderSide(color: BaseColor.border),
    ),
  ),
  dividerTheme: const DividerThemeData(
    color: BaseColor.border,
    thickness: 1,
    space: 1,
  ),
  iconTheme: const IconThemeData(color: BaseColor.inkHi, size: 20),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: BaseColor.canvas,
    isDense: false,
    labelStyle: BaseTypography.body.copyWith(color: BaseColor.ink),
    floatingLabelStyle: BaseTypography.bodyStrong.copyWith(
      color: BaseColor.brand,
    ),
    hintStyle: BaseTypography.body.copyWith(color: BaseColor.inkLo),
    helperStyle: BaseTypography.caption,
    errorStyle: BaseTypography.caption.copyWith(color: BaseColor.danger),
    contentPadding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 14.h),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12.r),
      borderSide: const BorderSide(color: BaseColor.border, width: 1.5),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12.r),
      borderSide: const BorderSide(color: BaseColor.border, width: 1.5),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12.r),
      borderSide: const BorderSide(color: BaseColor.brand, width: 1.5),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12.r),
      borderSide: const BorderSide(color: BaseColor.danger, width: 1.5),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12.r),
      borderSide: const BorderSide(color: BaseColor.danger, width: 1.5),
    ),
    disabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12.r),
      borderSide: const BorderSide(color: BaseColor.border, width: 1.5),
    ),
  ),
  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      backgroundColor: BaseColor.brand,
      foregroundColor: BaseColor.onBrand,
      disabledBackgroundColor: BaseColor.surfaceAlt,
      disabledForegroundColor: BaseColor.inkDim,
      elevation: 0,
      minimumSize: Size(0, 48.h),
      padding: EdgeInsets.symmetric(horizontal: 18.w),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.r)),
      textStyle: BaseTypography.button,
    ),
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      foregroundColor: BaseColor.inkHi,
      backgroundColor: BaseColor.surfaceAlt,
      side: const BorderSide(color: BaseColor.borderStrong),
      minimumSize: Size(0, 48.h),
      padding: EdgeInsets.symmetric(horizontal: 18.w),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.r)),
      textStyle: BaseTypography.button,
    ),
  ),
  textButtonTheme: TextButtonThemeData(
    style: TextButton.styleFrom(
      foregroundColor: BaseColor.brand,
      textStyle: BaseTypography.button,
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
    ),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      backgroundColor: BaseColor.brand,
      foregroundColor: BaseColor.onBrand,
      minimumSize: Size(0, 48.h),
      padding: EdgeInsets.symmetric(horizontal: 18.w),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.r)),
      textStyle: BaseTypography.button,
    ),
  ),
  chipTheme: ChipThemeData(
    backgroundColor: BaseColor.surfaceAlt,
    selectedColor: BaseColor.brand,
    disabledColor: BaseColor.surface,
    secondarySelectedColor: BaseColor.brandSoft,
    side: const BorderSide(color: BaseColor.border),
    labelStyle: BaseTypography.caption.copyWith(color: BaseColor.ink),
    secondaryLabelStyle: BaseTypography.caption.copyWith(
      color: BaseColor.onBrand,
    ),
    padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
    shape: const StadiumBorder(side: BorderSide(color: BaseColor.border)),
    showCheckmark: false,
  ),
  dialogTheme: DialogThemeData(
    backgroundColor: BaseColor.surfaceAlt,
    surfaceTintColor: BaseColor.surfaceAlt,
    elevation: 0,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20.r),
      side: const BorderSide(color: BaseColor.border),
    ),
    titleTextStyle: BaseTypography.h3,
    contentTextStyle: BaseTypography.body.copyWith(color: BaseColor.ink),
  ),
  bottomSheetTheme: BottomSheetThemeData(
    backgroundColor: BaseColor.surfaceAlt,
    surfaceTintColor: BaseColor.surfaceAlt,
    modalBackgroundColor: BaseColor.surfaceAlt,
    elevation: 0,
    showDragHandle: true,
    dragHandleColor: BaseColor.borderStrong,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28.r)),
    ),
  ),
  snackBarTheme: SnackBarThemeData(
    backgroundColor: BaseColor.surfaceHi,
    contentTextStyle: BaseTypography.body,
    actionTextColor: BaseColor.brand,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
    behavior: SnackBarBehavior.floating,
  ),
  tooltipTheme: TooltipThemeData(
    decoration: BoxDecoration(
      color: BaseColor.surfaceHi,
      borderRadius: BorderRadius.circular(8.r),
      border: Border.all(color: BaseColor.borderStrong),
    ),
    textStyle: BaseTypography.caption.copyWith(color: BaseColor.inkHi),
  ),
  switchTheme: SwitchThemeData(
    thumbColor: WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.selected)) return BaseColor.onBrand;
      return BaseColor.inkLo;
    }),
    trackColor: WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.selected)) return BaseColor.brand;
      return BaseColor.surfaceHi;
    }),
    trackOutlineColor: WidgetStateProperty.all(BaseColor.transparent),
  ),
  checkboxTheme: CheckboxThemeData(
    fillColor: WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.selected)) return BaseColor.brand;
      return BaseColor.surfaceAlt;
    }),
    checkColor: WidgetStateProperty.all(BaseColor.onBrand),
    side: const BorderSide(color: BaseColor.borderStrong, width: 1.5),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6.r)),
  ),
  radioTheme: RadioThemeData(
    fillColor: WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.selected)) return BaseColor.brand;
      return BaseColor.borderStrong;
    }),
  ),
  progressIndicatorTheme: const ProgressIndicatorThemeData(
    color: BaseColor.brand,
    linearTrackColor: BaseColor.surfaceAlt,
    circularTrackColor: BaseColor.surfaceAlt,
  ),
  textSelectionTheme: const TextSelectionThemeData(
    cursorColor: BaseColor.brand,
    selectionColor: BaseColor.brandSoft,
    selectionHandleColor: BaseColor.brand,
  ),
  tabBarTheme: TabBarThemeData(
    labelColor: BaseColor.brand,
    unselectedLabelColor: BaseColor.inkLo,
    labelStyle: BaseTypography.bodyStrong,
    unselectedLabelStyle: BaseTypography.body,
    indicatorColor: BaseColor.brand,
    indicatorSize: TabBarIndicatorSize.label,
    dividerColor: BaseColor.border,
  ),
  textTheme: GoogleFonts.plusJakartaSansTextTheme(ThemeData.dark().textTheme)
      .copyWith(
        displayLarge: BaseTypography.displayLg,
        displayMedium: BaseTypography.displayMd,
        headlineLarge: BaseTypography.h1,
        headlineMedium: BaseTypography.h2,
        headlineSmall: BaseTypography.h3,
        titleLarge: BaseTypography.h2,
        titleMedium: BaseTypography.h3,
        titleSmall: BaseTypography.bodyStrong,
        bodyLarge: BaseTypography.bodyLg,
        bodyMedium: BaseTypography.body,
        bodySmall: BaseTypography.small,
        labelLarge: BaseTypography.button,
        labelMedium: BaseTypography.caption,
        labelSmall: BaseTypography.overline,
      ),
);
