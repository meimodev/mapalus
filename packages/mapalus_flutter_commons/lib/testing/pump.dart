import 'package:flutter_test/flutter_test.dart';

/// Bounded pump loops. `pumpAndSettle` never settles while a live `GoogleMap`
/// (or any continuously-animating native view) is on screen, so integration
/// tests pump in fixed steps and poll a condition instead. See ADR-0011.

/// Pumps frames until [finder] matches at least one widget, or throws on
/// [timeout].
Future<void> pumpUntil(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 20),
  Duration step = const Duration(milliseconds: 250),
}) async {
  final end = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(end)) {
    await tester.pump(step);
    if (finder.evaluate().isNotEmpty) return;
  }
  throw TestFailure('pumpUntil timed out waiting for: $finder');
}

/// Pumps frames until [finder] matches nothing, or throws on [timeout].
Future<void> pumpUntilGone(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 20),
  Duration step = const Duration(milliseconds: 250),
}) async {
  final end = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(end)) {
    await tester.pump(step);
    if (finder.evaluate().isEmpty) return;
  }
  throw TestFailure('pumpUntilGone timed out; still present: $finder');
}

/// Pumps frames for a fixed wall-clock window (e.g. to let a live map render).
Future<void> pumpFor(
  WidgetTester tester,
  Duration duration, {
  Duration step = const Duration(milliseconds: 250),
}) async {
  final end = DateTime.now().add(duration);
  while (DateTime.now().isBefore(end)) {
    await tester.pump(step);
  }
}
