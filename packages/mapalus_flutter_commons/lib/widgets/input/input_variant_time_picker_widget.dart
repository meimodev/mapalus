import 'package:flutter/material.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';

class InputVariantTimePickerWidget extends StatefulWidget {
  const InputVariantTimePickerWidget({
    super.key,
    required this.hint,
    required this.currentInputValue,
    required this.onChanged,
    this.borderColor,
    this.endIcon,
    this.backgroundColor,
  });

  final String hint;
  final String? currentInputValue;
  final ValueChanged<String> onChanged;
  final IconData? endIcon;
  final Color? borderColor;
  final Color? backgroundColor;

  @override
  State<InputVariantTimePickerWidget> createState() =>
      _InputVariantTimePickerWidgetState();
}

class _InputVariantTimePickerWidgetState
    extends State<InputVariantTimePickerWidget> {
  String currentValue = "";

  @override
  void initState() {
    super.initState();
    if (widget.currentInputValue != null) {
      currentValue = widget.currentInputValue!;
    }
  }

  @override
  void didUpdateWidget(covariant InputVariantTimePickerWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.currentInputValue != null &&
        widget.currentInputValue != currentValue) {
      setState(() {
        currentValue = widget.currentInputValue!;
      });
    }
  }

  TimeOfDay _parseTime(String time) {
    if (time.isEmpty) return const TimeOfDay(hour: 8, minute: 0);
    final parts = time.split(':');
    final h = int.tryParse(parts.first);
    final m = parts.length > 1 ? int.tryParse(parts[1]) : 0;
    if (h == null) return const TimeOfDay(hour: 8, minute: 0);
    return TimeOfDay(hour: h, minute: m ?? 0);
  }

  String _formatTime(TimeOfDay tod) {
    final h = tod.hour.toString().padLeft(2, '0');
    final m = tod.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _parseTime(currentValue),
      helpText: 'Pilih jam',
      cancelText: 'Batal',
      confirmText: 'Pilih',
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          timePickerTheme: TimePickerThemeData(
            backgroundColor: context.colors.surface,
            dialHandColor: context.colors.brand,
            hourMinuteColor: WidgetStateColor.resolveWith(
              (states) => states.contains(WidgetState.selected)
                  ? context.colors.brand
                  : context.colors.surfaceHi,
            ),
            hourMinuteTextColor: WidgetStateColor.resolveWith(
              (states) => states.contains(WidgetState.selected)
                  ? context.colors.onBrand
                  : context.colors.inkHi,
            ),
            timeSelectorSeparatorColor: WidgetStatePropertyAll(
              context.colors.inkHi,
            ),
          ),
        ),
        // The apps write every time as 08:00 or 21:00.
        child: MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
          child: child!,
        ),
      ),
    );
    if (picked != null) {
      final formatted = _formatTime(picked);
      setState(() {
        currentValue = formatted;
      });
      widget.onChanged(formatted);
    }
  }

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(BaseSize.radiusMd);
    return Material(
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(
          color: widget.borderColor ?? context.colors.fieldBorder,
        ),
      ),
      color: widget.backgroundColor ?? context.colors.surface,
      child: InkWell(
        onTap: _pickTime,
        borderRadius: radius,
        child: Padding(
          padding: EdgeInsets.all(BaseSize.w12),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  currentValue.isEmpty ? widget.hint : currentValue,
                  style: context.text.h2.tabular,
                ),
              ),
              Icon(
                widget.endIcon ?? Icons.schedule_rounded,
                size: 20,
                color: context.colors.inkLo,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
