import 'package:flutter/material.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';

import 'input_variant_text_widget.dart';
import 'input_variant_time_picker_widget.dart';

enum InputWidgetVariant { text, timePicker }

class InputWidget extends StatefulWidget {
  const InputWidget.text({
    super.key,
    this.maxLines = 1,
    this.hint,
    this.label,
    this.onChanged,
    this.controller,
    this.currentInputValue,
    this.endIcon,
    this.startIcon,
    this.textInputType,
    this.borderColor,
    this.errorText,
    this.backgroundColor,
    this.autoValidateMode = AutovalidateMode.always,
    this.validators,
  }) : variant = InputWidgetVariant.text;

  const InputWidget.timePicker({
    super.key,
    required this.label,
    required this.hint,
    this.onChanged,
    this.currentInputValue,
    this.endIcon,
    this.errorText,
    this.backgroundColor,
    this.autoValidateMode = AutovalidateMode.always,
    this.validators,
  }) : controller = null,
       maxLines = 1,
       textInputType = null,
       borderColor = null,
       startIcon = null,
       variant = InputWidgetVariant.timePicker;

  final int? maxLines;
  final String? hint;
  final String? label;
  final InputWidgetVariant variant;
  final void Function(String value)? onChanged;
  final String? errorText;

  //variant text
  final TextEditingController? controller;
  final IconData? endIcon;
  final IconData? startIcon;
  final Color? borderColor;
  final Color? backgroundColor;
  final String? currentInputValue;
  final TextInputType? textInputType;

  final AutovalidateMode? autoValidateMode;
  final String? Function(String)? validators;

  @override
  State<InputWidget> createState() => _InputWidgetState();
}

class _InputWidgetState extends State<InputWidget> {
  String errorMessage = '';
  final Debounce debounce = Debounce(const Duration(milliseconds: 400));

  @override
  void initState() {
    super.initState();
    setState(() {
      errorMessage = widget.errorText ?? "";
    });
  }

  void validateInput(String input) {
    if (widget.validators != null) {
      final validators = widget.validators!;
      final res = validators(input) ?? "";
      setState(() {
        errorMessage = res;
      });
    }
  }

  void onChanged(String val) {
    debounce.call(() {
      validateInput(val);
      if (widget.onChanged != null) {
        widget.onChanged!(val);
      }
    });
  }

  Color? get borderColor => errorMessage.isNotEmpty
      ? context.colors.danger.withValues(alpha: .5)
      : widget.borderColor;

  @override
  Widget build(BuildContext context) {
    String? currentInputValue = widget.currentInputValue;
    if (widget.textInputType == TextInputType.number) {
      if (widget.currentInputValue != null) {
        if (widget.currentInputValue!.startsWith("0")) {
          currentInputValue = null;
        }
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildLabelWidget(),
        widget.variant == InputWidgetVariant.timePicker
            ? InputVariantTimePickerWidget(
                hint: widget.hint ?? '',
                currentInputValue: widget.currentInputValue,
                // At once: a wait would lose the time when "Simpan" is tapped quickly.
                onChanged: (value) {
                  validateInput(value);
                  widget.onChanged?.call(value);
                },
                endIcon: widget.endIcon,
                borderColor: borderColor,
                backgroundColor: widget.backgroundColor,
              )
            : const SizedBox(),
        widget.variant == InputWidgetVariant.text
            ? InputVariantTextWidget(
                onChanged: onChanged,
                maxLines: widget.maxLines,
                hint: widget.hint,
                controller: widget.controller,
                endIcon: widget.endIcon,
                textInputType: widget.textInputType,
                borderColor: borderColor,
                backgroundColor: widget.backgroundColor,
                currentInputValue: currentInputValue,
              )
            : const SizedBox(),
        _buildErrorWidget(),
      ],
    );
  }

  Widget _buildLabelWidget() {
    if (widget.label == null || widget.label!.isEmpty) {
      return const SizedBox();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          widget.label!,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: context.text.small.copyWith(color: context.colors.inkLo),
        ),
        Gap.h6,
      ],
    );
  }

  Widget _buildErrorWidget() {
    if (errorMessage.isEmpty) {
      return const SizedBox();
    }

    return Padding(
      padding: EdgeInsets.only(top: BaseSize.customHeight(3)),
      child: Text(
        errorMessage,
        maxLines: 1,
        textAlign: TextAlign.left,
        overflow: TextOverflow.ellipsis,
        style: context.text.small.copyWith(color: context.colors.danger),
      ),
    );
  }
}
