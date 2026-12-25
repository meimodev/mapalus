import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../shared/shared.dart';

/// Mapalus DS — App bar.
///
/// Flat against canvas, optional back leading, optional trailing actions,
/// optional large-title mode (Fraunces display).
class MAppBar extends StatelessWidget implements PreferredSizeWidget {
  const MAppBar({
    super.key,
    this.title,
    this.subtitle,
    this.leading,
    this.actions,
    this.showBack = true,
    this.onBack,
    this.center = false,
    this.large = false,
    this.background,
  });

  final String? title;
  final String? subtitle;
  final Widget? leading;
  final List<Widget>? actions;
  final bool showBack;
  final VoidCallback? onBack;
  final bool center;
  final bool large;
  final Color? background;

  @override
  Size get preferredSize =>
      // On a small phone 56.h is lower than the buttons in it.
      Size.fromHeight(large ? 100.h : math.max(56.h, 48));

  @override
  Widget build(BuildContext context) {
    final hasBack =
        leading != null || (showBack && Navigator.of(context).canPop());

    return Material(
      color: background ?? BaseColor.canvas,
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: preferredSize.height,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 8.w),
            child: large
                ? _buildLarge(context, hasBack)
                : _buildStandard(context, hasBack),
          ),
        ),
      ),
    );
  }

  Widget _buildStandard(BuildContext context, bool hasBack) {
    return Row(
      children: [
        if (hasBack) leading ?? _backButton(context) else SizedBox(width: 8.w),
        Expanded(
          child: title == null
              ? const SizedBox.shrink()
              : Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8.w),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: center
                        ? CrossAxisAlignment.center
                        : CrossAxisAlignment.start,
                    children: [
                      Text(title!, style: BaseTypography.h3),
                      if (subtitle != null)
                        Text(subtitle!, style: BaseTypography.caption),
                    ],
                  ),
                ),
        ),
        if (actions != null) ...actions!,
      ],
    );
  }

  Widget _buildLarge(BuildContext context, bool hasBack) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 48.h,
          child: Row(
            children: [
              if (hasBack) leading ?? _backButton(context),
              const Spacer(),
              if (actions != null) ...actions!,
            ],
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 0),
          child: Text(
            title ?? '',
            style: BaseTypography.displayMd.copyWith(
              fontSize: 26.sp,
              height: 32 / 26,
            ),
          ),
        ),
      ],
    );
  }

  Widget _backButton(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
      color: BaseColor.inkHi,
      onPressed: onBack ?? () => Navigator.of(context).maybePop(),
    );
  }
}

/// Circular back button used inside content (e.g. floating over images).
class MCircleBack extends StatelessWidget {
  const MCircleBack({super.key, this.onTap, this.icon});

  final VoidCallback? onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap ?? () => Navigator.of(context).maybePop(),
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: 40.w,
        height: 40.w,
        decoration: BoxDecoration(
          color: BaseColor.surface,
          shape: BoxShape.circle,
          border: Border.all(color: BaseColor.border),
        ),
        alignment: Alignment.center,
        child: Icon(
          icon ?? Icons.arrow_back_ios_new_rounded,
          size: 16.sp,
          color: BaseColor.inkHi,
        ),
      ),
    );
  }
}

/// System chrome helper for screens that own their status bar.
SystemUiOverlayStyle get mDarkOverlay => const SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarIconBrightness: Brightness.light,
  statusBarBrightness: Brightness.dark,
  systemNavigationBarColor: BaseColor.canvas,
  systemNavigationBarIconBrightness: Brightness.light,
);
