import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';

import 'theme.dart';

/// Mapalus Design System — Global ThemeData.
///
/// Built once, when first read: the text sizes need ScreenUtil, and a new one at every build of the
/// app would start a theme animation.
final ThemeData appDarkTheme = _theme(AppColors.dark);
final ThemeData appLightTheme = _theme(AppColors.light);

ThemeData _theme(AppColors c) {
  final light = c.brightness == Brightness.light;
  final base = light ? ThemeData.light() : ThemeData.dark();
  // On a control filled with [AppColors.brandInk], which is dark in light mode.
  final onBrandInk = light ? Colors.white : c.onBrand;
  // Of the icons in the bars of the phone.
  final icons = light ? Brightness.dark : Brightness.light;
  return base.copyWith(
    extensions: [c],
    brightness: c.brightness,
    primaryColor: c.brand,
    scaffoldBackgroundColor: c.canvas,
    canvasColor: c.canvas,
    cardColor: c.surface,
    dividerColor: c.border,
    splashColor: c.brandSoft,
    highlightColor: c.brandSoft,
    hoverColor: c.surfaceHi,
    focusColor: c.brandRing,
    colorScheme: base.colorScheme.copyWith(
      primary: c.brandInk,
      onPrimary: onBrandInk,
      primaryContainer: c.brand,
      onPrimaryContainer: c.onBrand,
      secondary: c.brandInk,
      onSecondary: onBrandInk,
      surface: c.surface,
      onSurface: c.inkHi,
      surfaceContainerHighest: c.surfaceHi,
      surfaceContainerHigh: c.surfaceAlt,
      surfaceContainer: c.surface,
      surfaceContainerLow: c.canvas,
      surfaceContainerLowest: c.canvas,
      error: c.danger,
      onError: Colors.white,
      outline: c.border,
      outlineVariant: c.borderStrong,
      shadow: Colors.black,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: c.canvas,
      surfaceTintColor: c.canvas,
      foregroundColor: c.inkHi,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: c.text.h3,
      iconTheme: IconThemeData(color: c.inkHi, size: 22),
      systemOverlayStyle: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: icons,
        statusBarBrightness: c.brightness,
        systemNavigationBarColor: c.canvas,
        systemNavigationBarIconBrightness: icons,
      ),
    ),
    bottomNavigationBarTheme: BottomNavigationBarThemeData(
      backgroundColor: c.surface,
      selectedItemColor: c.brandInk,
      unselectedItemColor: c.inkLo,
      type: BottomNavigationBarType.fixed,
      showSelectedLabels: true,
      showUnselectedLabels: true,
      elevation: 0,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: c.surface,
      indicatorColor: c.brandSoft,
      surfaceTintColor: c.surface,
      elevation: 0,
      height: 64,
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return c.text.tab.copyWith(color: c.brandInk);
        }
        return c.text.tab;
      }),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return IconThemeData(color: c.brandInk, size: 22);
        }
        return IconThemeData(color: c.inkLo, size: 22);
      }),
    ),
    cardTheme: CardThemeData(
      color: c.surface,
      surfaceTintColor: c.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16.r),
        side: BorderSide(color: c.border),
      ),
    ),
    dividerTheme: DividerThemeData(color: c.border, thickness: 1, space: 1),
    iconTheme: IconThemeData(color: c.inkHi, size: 20),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: c.canvas,
      isDense: false,
      labelStyle: c.text.body.copyWith(color: c.ink),
      floatingLabelStyle: c.text.bodyStrong.copyWith(color: c.brandInk),
      hintStyle: c.text.body.copyWith(color: c.inkLo),
      helperStyle: c.text.caption,
      errorStyle: c.text.caption.copyWith(color: c.danger),
      contentPadding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 14.h),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.r),
        borderSide: BorderSide(color: c.fieldBorder, width: 1.5),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.r),
        borderSide: BorderSide(color: c.fieldBorder, width: 1.5),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.r),
        borderSide: BorderSide(color: c.brandInk, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.r),
        borderSide: BorderSide(color: c.danger, width: 1.5),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.r),
        borderSide: BorderSide(color: c.danger, width: 1.5),
      ),
      disabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.r),
        borderSide: BorderSide(color: c.fieldBorder, width: 1.5),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: c.brand,
        foregroundColor: c.onBrand,
        disabledBackgroundColor: c.surfaceAlt,
        disabledForegroundColor: c.inkDim,
        elevation: 0,
        minimumSize: Size(0, 48.h),
        padding: EdgeInsets.symmetric(horizontal: 18.w),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16.r),
        ),
        textStyle: c.text.button,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: c.inkHi,
        backgroundColor: c.surfaceAlt,
        side: BorderSide(color: c.borderStrong),
        minimumSize: Size(0, 48.h),
        padding: EdgeInsets.symmetric(horizontal: 18.w),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16.r),
        ),
        textStyle: c.text.button,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: c.brandInk,
        textStyle: c.text.button,
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12.r),
        ),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: c.brand,
        foregroundColor: c.onBrand,
        minimumSize: Size(0, 48.h),
        padding: EdgeInsets.symmetric(horizontal: 18.w),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16.r),
        ),
        textStyle: c.text.button,
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: c.surfaceAlt,
      selectedColor: c.brand,
      disabledColor: c.surface,
      secondarySelectedColor: c.brandSoft,
      side: BorderSide(color: c.border),
      labelStyle: c.text.caption.copyWith(color: c.ink),
      secondaryLabelStyle: c.text.caption.copyWith(color: c.onBrand),
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
      shape: StadiumBorder(side: BorderSide(color: c.border)),
      showCheckmark: false,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: c.sheet,
      surfaceTintColor: c.sheet,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20.r),
        side: BorderSide(color: c.border),
      ),
      titleTextStyle: c.text.h3,
      contentTextStyle: c.text.body.copyWith(color: c.ink),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: c.sheet,
      surfaceTintColor: c.sheet,
      modalBackgroundColor: c.sheet,
      elevation: 0,
      showDragHandle: true,
      dragHandleColor: c.borderStrong,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28.r)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: c.surfaceHi,
      contentTextStyle: c.text.body,
      actionTextColor: c.brandInk,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
      behavior: SnackBarBehavior.floating,
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: c.surfaceHi,
        borderRadius: BorderRadius.circular(8.r),
        border: Border.all(color: c.borderStrong),
      ),
      textStyle: c.text.caption.copyWith(color: c.inkHi),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return onBrandInk;
        return c.inkLo;
      }),
      trackColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return c.brandInk;
        return c.surfaceHi;
      }),
      trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return c.brandInk;
        return c.surfaceAlt;
      }),
      checkColor: WidgetStateProperty.all(onBrandInk),
      side: BorderSide(color: c.borderStrong, width: 1.5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6.r)),
    ),
    radioTheme: RadioThemeData(
      fillColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return c.brandInk;
        return c.borderStrong;
      }),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: c.brandInk,
      linearTrackColor: c.surfaceAlt,
      circularTrackColor: c.surfaceAlt,
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: c.brandInk,
      selectionColor: c.brandSoft,
      selectionHandleColor: c.brandInk,
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: c.brandInk,
      unselectedLabelColor: c.inkLo,
      labelStyle: c.text.bodyStrong,
      unselectedLabelStyle: c.text.body,
      indicatorColor: c.brandInk,
      indicatorSize: TabBarIndicatorSize.label,
      dividerColor: c.border,
    ),
    textTheme: GoogleFonts.figtreeTextTheme(base.textTheme).copyWith(
      displayLarge: c.text.displayLg,
      displayMedium: c.text.displayMd,
      headlineLarge: c.text.h1,
      headlineMedium: c.text.h2,
      headlineSmall: c.text.h3,
      titleLarge: c.text.h2,
      titleMedium: c.text.h3,
      titleSmall: c.text.bodyStrong,
      bodyLarge: c.text.bodyLg,
      bodyMedium: c.text.body,
      bodySmall: c.text.small,
      labelLarge: c.text.button,
      labelMedium: c.text.caption,
      labelSmall: c.text.overline,
    ),
  );
}
