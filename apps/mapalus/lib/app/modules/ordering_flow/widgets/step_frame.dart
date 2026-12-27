import 'package:flutter/material.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

/// The top of an ordering step: back, what this step is, and the shop ordered from.
class StepHeader extends StatelessWidget {
  const StepHeader({
    super.key,
    required this.title,
    required this.shopName,
    required this.onBack,
  });

  final String title;
  final String? shopName;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 0),
    child: Row(
      children: [
        Semantics(
          button: true,
          label: 'Kembali',
          child: MCircleBack(onTap: onBack),
        ),
        SizedBox(width: 12.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: context.text.displayMd.copyWith(
                  fontSize: 24.sp,
                  height: 1.25,
                  letterSpacing: -0.4,
                ),
              ),
              if (shopName case final name?)
                Text(
                  name,
                  style: context.text.small,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
            ],
          ),
        ),
      ],
    ),
  );
}

/// Names a group on an ordering step.
class StepHeading extends StatelessWidget {
  const StepHeading(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) => Text(
    label,
    style: context.text.displayMd.copyWith(
      fontSize: 20.sp,
      height: 1.2,
      letterSpacing: -0.4,
    ),
  );
}

/// The foot of an ordering step: what it costs, and the way on.
class StepFooter extends StatelessWidget {
  const StepFooter({
    super.key,
    required this.label,
    required this.amount,
    required this.button,
    required this.onNext,
  });

  final String label;
  final String amount;
  final String button;

  /// Null while something is still missing.
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 12.h),
    decoration: BoxDecoration(
      color: context.colors.canvas,
      border: Border(top: BorderSide(color: context.colors.border)),
    ),
    child: SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(child: Text(label, style: context.text.caption)),
              Text(
                amount,
                style: context.text.h3.tabular.copyWith(
                  color: context.colors.brandInk,
                ),
              ),
            ],
          ),
          SizedBox(height: 12.h),
          MButton(
            full: true,
            size: MButtonSize.lg,
            label: button,
            onPressed: onNext,
          ),
        ],
      ),
    ),
  );
}
