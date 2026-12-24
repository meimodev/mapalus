import 'package:flutter/material.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

/// A button for one server call: busy while it runs, so it can't be sent twice, and says why if it
/// fails.
class AsyncButton extends StatefulWidget {
  const AsyncButton({
    super.key,
    required this.label,
    required this.action,
    this.variant = MButtonVariant.primary,
  });

  final String label;
  final Future<void> Function() action;
  final MButtonVariant variant;

  @override
  State<AsyncButton> createState() => _AsyncButtonState();
}

class _AsyncButtonState extends State<AsyncButton> {
  bool _busy = false;

  Future<void> _run() async {
    setState(() => _busy = true);
    await tryOrTell(context, widget.action);
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) => MButton(
    label: widget.label,
    variant: widget.variant,
    full: true,
    loading: _busy,
    onPressed: _busy ? null : _run,
  );
}
