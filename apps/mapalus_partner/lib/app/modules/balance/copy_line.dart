import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

/// Text with a button that copies it.
class CopyLine extends StatefulWidget {
  const CopyLine(
    this.text, {
    super.key,
    this.label = '',
    required this.tooltip,
    required this.style,
  });

  final String text;

  /// Before the text, and not copied.
  final String label;
  final String tooltip;
  final TextStyle style;

  @override
  State<CopyLine> createState() => _CopyLineState();
}

class _CopyLineState extends State<CopyLine> {
  bool _copied = false;

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.text));
    // Said by the icon: a message at the bottom would be behind a sheet.
    if (mounted) setState(() => _copied = true);
  }

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Flexible(
        child: Text('${widget.label}${widget.text}', style: widget.style),
      ),
      IconButton(
        tooltip: _copied ? 'Tersalin' : widget.tooltip,
        iconSize: 18.sp,
        color: _copied ? context.colors.success : context.colors.inkLo,
        icon: Icon(_copied ? Icons.check_rounded : Icons.copy_rounded),
        onPressed: _copy,
      ),
    ],
  );
}
