import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';

/// Uppercase muted section label above a [ProfilGroup]: on Profil and in both apps' Pengaturan.
class ProfilSectionLabel extends StatelessWidget {
  const ProfilSectionLabel(this.label, {super.key, this.padding});

  final String label;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding ?? EdgeInsets.fromLTRB(4.w, 4.h, 4.w, 8.h),
      child: Text(
        label.toUpperCase(),
        style: context.text.overline.copyWith(
          color: context.colors.inkLo,
          letterSpacing: 0.6,
        ),
      ),
    );
  }
}

/// Rounded surface card that hosts a vertical list of [ProfilRow]s with
/// hairline dividers between them. Maps to the grouped row pattern in
/// `screens-pesanan-profil.jsx`.
class ProfilGroup extends StatelessWidget {
  const ProfilGroup({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.colors.surface,
        border: Border.all(color: context.colors.border),
        borderRadius: BorderRadius.circular(20.r),
      ),
      clipBehavior: Clip.antiAlias,
      // Its own, or the card's color hides what shows under a finger.
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i != 0) Divider(height: 1, color: context.colors.border),
              children[i],
            ],
          ],
        ),
      ),
    );
  }
}

/// A single tappable row: leading icon tile, title, optional detail/subtitle,
/// optional trailing widget (defaults to a chevron when [onTap] is set).
class ProfilRow extends StatelessWidget {
  const ProfilRow({
    super.key,
    required this.icon,
    required this.label,
    this.detail,
    this.onTap,
    this.trailing,
    this.iconColor,
    this.showChevron = true,
  });

  final IconData icon;
  final String label;
  final String? detail;
  final VoidCallback? onTap;
  final Widget? trailing;

  /// Amber on a raised tile when not given.
  final Color? iconColor;
  final bool showChevron;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.all(14.w),
        child: Row(
          children: [
            Container(
              width: 32.w,
              height: 32.w,
              decoration: context.colors.tile(
                radius: 8.r,
                fill: context.colors.surfaceAlt,
              ),
              alignment: Alignment.center,
              child: Icon(
                icon,
                size: 16.sp,
                color: iconColor ?? context.colors.brand,
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: context.text.body.w500.copyWith(
                      color: context.colors.inkHi,
                    ),
                  ),
                  if (detail != null) ...[
                    SizedBox(height: 2.h),
                    Text(
                      detail!,
                      style: context.text.caption.copyWith(
                        color: context.colors.inkLo,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null)
              trailing!
            else if (showChevron && onTap != null)
              Icon(
                Icons.chevron_right_rounded,
                size: 18.sp,
                color: context.colors.inkLo,
              ),
          ],
        ),
      ),
    );
  }
}
