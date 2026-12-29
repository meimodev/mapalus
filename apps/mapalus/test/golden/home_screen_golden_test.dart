import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapalus/app/modules/modules.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_flutter_commons/testing.dart';

import 'golden_harness.dart';

void main() {
  useOfflineHttp();

  testWidgets('home hub — signed out', (tester) async {
    await setGoldenSurface(tester);

    // Pin the clock so `_greeting()` is stable (09:00 → "Selamat pagi").
    await withClock(Clock.fixed(DateTime(2026, 1, 1, 9)), () async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            // Signed out (Tamu), without constructing repos / hitting Firebase.
            currentUserProvider.overrideWithValue(null),
            // Stream-provider: no unread badge.
            hasUnreadNotificationProvider.overrideWith(
              (ref) => Stream.value(false),
            ),
          ],
          child: goldenApp(const HomeScreen()),
        ),
      );
      await loadGoldenFonts(tester);

      await expectGoldens(
        tester,
        find.byType(HomeScreen),
        'goldens/home_screen',
      );
    });
  });
}
