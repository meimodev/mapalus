/// Test support for the Mapalus apps — human gate, bounded pump loops (ADR-0011) and image tests.
///
/// Import via `package:mapalus_flutter_commons/testing.dart`. This entrypoint is
/// deliberately NOT re-exported from the main `mapalus_flutter_commons.dart`
/// barrel: it depends on `flutter_test`/`integration_test`, and keeping it off
/// the barrel stops application code importing it by accident. Use it only from
/// `integration_test/` (and `test/`).
library;

export 'testing/golden.dart';
export 'testing/human_gate.dart';
export 'testing/pump.dart';
