import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Mandatory human-input gate for integration tests (see ADR-0011).
///
/// When a test reaches a step a real person must perform — pan a native
/// `GoogleMap`, answer an OS permission dialog, act on a second device/app, or
/// confirm a real push/OTP arrived — call [humanGate]. It injects a full-screen
/// overlay into the running app's root [Overlay] showing [instruction] and a
/// "Lanjutkan" button, then pumps until the operator taps it. App state is
/// untouched (no `pumpWidget` swap), so the test resumes exactly where it
/// paused.
///
/// Use this ONLY when the human step is the subject of the test or genuinely
/// unautomatable. Routine "be logged in" preconditions use the emulator login
/// helper instead — do not gate those.
///
/// Throws [TestFailure] if no tap arrives within [timeout].
Future<void> humanGate(
  WidgetTester tester,
  String instruction, {
  Duration timeout = const Duration(minutes: 5),
  String confirmLabel = 'Lanjutkan',
}) async {
  final overlay = tester.firstState<OverlayState>(find.byType(Overlay));
  final completer = Completer<void>();

  final entry = OverlayEntry(
    builder: (context) => _HumanGateOverlay(
      instruction: instruction,
      confirmLabel: confirmLabel,
      onConfirm: () {
        if (!completer.isCompleted) completer.complete();
      },
    ),
  );
  overlay.insert(entry);

  // ignore: avoid_print
  print(
    '\n>>> HUMAN GATE: $instruction — tap "$confirmLabel" to continue <<<\n',
  );

  final deadline = DateTime.now().add(timeout);
  try {
    while (!completer.isCompleted) {
      if (DateTime.now().isAfter(deadline)) {
        throw TestFailure('humanGate timed out after $timeout: $instruction');
      }
      await tester.pump(const Duration(milliseconds: 200));
    }
  } finally {
    entry.remove();
    await tester.pump();
  }
}

class _HumanGateOverlay extends StatelessWidget {
  const _HumanGateOverlay({
    required this.instruction,
    required this.confirmLabel,
    required this.onConfirm,
  });

  final String instruction;
  final String confirmLabel;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: 0.82),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.pan_tool_alt, color: Colors.white, size: 48),
              const SizedBox(height: 16),
              const Text(
                'Tindakan manual diperlukan',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                instruction,
                style: const TextStyle(color: Colors.white70, fontSize: 15),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 28),
              FilledButton(onPressed: onConfirm, child: Text(confirmLabel)),
            ],
          ),
        ),
      ),
    );
  }
}
