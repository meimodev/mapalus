import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:mapalus_flutter_commons/providers.dart';

/// Builds a button that sends an SMS code. [builder] gets when the next code may be sent, counting
/// down, or null if that is now.
class CodeWait extends ConsumerStatefulWidget {
  const CodeWait({super.key, required this.builder});

  final Widget Function(BuildContext context, String? wait) builder;

  @override
  ConsumerState<CodeWait> createState() => _CodeWaitState();
}

class _CodeWaitState extends ConsumerState<CodeWait> {
  Timer? _tick;

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authRepoProvider);
    final wait = auth.codeWait;
    _tick?.cancel();
    if (wait == Duration.zero) return widget.builder(context, null);
    _tick = Timer(const Duration(seconds: 1), () => setState(() {}));
    return widget.builder(
      context,
      wait <= const Duration(minutes: 1)
          ? 'Kirim lagi dalam ${(wait.inMilliseconds / 1000).ceil()} detik'
          // The minute after, as this shows no seconds.
          : 'Kirim lagi pukul ${DateFormat('HH.mm').format(auth.now().add(wait + const Duration(minutes: 1)))}',
    );
  }
}
