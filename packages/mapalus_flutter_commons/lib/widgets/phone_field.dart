import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';
import 'package:mapalus_flutter_commons/widgets/mapalus_ds/mapalus_ds.dart';

/// An Indonesian mobile number, typed after a fixed +62. For a number that is already known, start
/// [controller] with [textOf].
class PhoneField extends StatelessWidget {
  const PhoneField({
    super.key,
    required this.controller,
    required this.label,
    this.error,
    this.enabled = true,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final String? error;
  final bool enabled;
  final ValueChanged<String>? onSubmitted;

  static const _formatter = IndonesianPhoneInputFormatter();

  /// `+628123456789` as it looks here: `812 3456 789`.
  static String textOf(String phone) => _formatter
      .formatEditUpdate(
        TextEditingValue.empty,
        TextEditingValue(text: phone.phoneNationalDigits),
      )
      .text;

  @override
  Widget build(BuildContext context) => MField(
    label: label,
    placeholder: '812 3456 7890',
    controller: controller,
    enabled: enabled,
    keyboardType: TextInputType.phone,
    textInputAction: TextInputAction.done,
    inputFormatters: const [_formatter],
    error: error,
    onSubmitted: onSubmitted,
    leading: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('🇮🇩', style: TextStyle(fontSize: 16.sp)),
        SizedBox(width: 6.w),
        Text(
          '+62',
          style: context.text.bodyMedium.copyWith(color: context.colors.inkHi),
        ),
        SizedBox(width: 8.w),
        Container(width: 1, height: 18.h, color: context.colors.border),
      ],
    ),
  );
}
