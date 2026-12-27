import 'package:flutter/material.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';

class CardPartnerStatusWidget extends StatelessWidget {
  const CardPartnerStatusWidget({
    super.key,
    required this.title,
    required this.value,
    this.color,
    this.onPressed,
  });

  final String title;
  final String value;
  final VoidCallback? onPressed;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.colors.surface,
      clipBehavior: Clip.hardEdge,
      borderOnForeground: false,
      shape: ContinuousRectangleBorder(
        side: BorderSide(color: color ?? context.colors.border, width: 3),
        borderRadius: BorderRadius.circular(BaseSize.radiusMd),
      ),
      child: InkWell(
        onTap: onPressed,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: BaseSize.w12,
            vertical: BaseSize.h12,
          ),
          child: Column(
            children: [
              Text(
                title,
                style: context.text.small.copyWith(color: context.colors.inkLo),
              ),
              Gap.h4,
              Text(
                value,
                style: context.text.h3.copyWith(
                  color: color ?? context.colors.inkHi,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
