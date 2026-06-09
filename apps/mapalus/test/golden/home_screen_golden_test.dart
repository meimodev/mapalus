import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapalus/app/modules/home/home/home_state.dart';
import 'package:mapalus/app/modules/modules.dart';

import 'golden_harness.dart';

/// Stand-in for the Firebase-backed home notifier: signed-out, not loading,
/// so the golden renders the editorial greeting + service cards + sign-in row
/// deterministically (no network, no auth).
class _SignedOutHomeNotifier extends HomeNotifier {
  @override
  Future<HomeState> build() async => const HomeState(loading: false);
}

void main() {
  useOfflineHttp();

  testWidgets('home hub — signed out', (tester) async {
    await setGoldenSurface(tester);

    // Pin the clock so `_greeting()` is stable (09:00 → "Selamat pagi").
    await withClock(Clock.fixed(DateTime(2026, 1, 1, 9)), () async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            homeProvider.overrideWith(_SignedOutHomeNotifier.new),
            // Stream-provider: no unread badge.
            unreadNotificationCountProvider.overrideWith(
              (ref) => Stream.value(0),
            ),
          ],
          child: goldenApp(const HomeScreen()),
        ),
      );
      await loadGoldenFonts(tester);

      await expectLater(
        find.byType(HomeScreen),
        matchesGoldenFile('goldens/home_screen.png'),
      );
    });
  });
}
