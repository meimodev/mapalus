import 'package:flutter/material.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';
import 'package:pinput/pinput.dart';

class PinPickerWidget extends StatelessWidget {
  const PinPickerWidget({
    super.key,
    this.errorText,
    this.controller,
    required this.onCompletedPin,
    required this.label,
  });

  final void Function(String value) onCompletedPin;
  final String? errorText;
  final String label;
  final TextEditingController? controller;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Gap.h24,
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: context.text.small.copyWith(color: context.colors.inkLo),
        ),
        Gap.h6,
        Pinput(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.number,
          defaultPinTheme: PinTheme(
            textStyle: context.text.bodyMedium.w600,
            padding: EdgeInsets.symmetric(
              vertical: BaseSize.h12,
              horizontal: BaseSize.w12,
            ),
            decoration: BoxDecoration(
              color: context.colors.surface,
              border: Border.all(color: context.colors.brandInk),
              borderRadius: BorderRadius.circular(BaseSize.radiusMd),
            ),
          ),
          length: 6,
          onCompleted: onCompletedPin,
        ),
        errorText == null ? const SizedBox() : Gap.h6,
        errorText == null
            ? const SizedBox()
            : Text(
                errorText!,
                style: context.text.small.copyWith(
                  color: context.colors.danger,
                ),
                textAlign: TextAlign.center,
              ),
        Gap.h12,
      ],
    );
  }
}
