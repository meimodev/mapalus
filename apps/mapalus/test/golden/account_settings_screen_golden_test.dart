import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapalus/app/modules/account_settings/account_settings_state.dart';
import 'package:mapalus/app/modules/modules.dart';

import 'golden_harness.dart';

/// Stand-in for the Firebase-backed profil notifier: signed-out, not loading,
/// fixed version string — renders the full hub (profile card + Akun/Bantuan
/// groups) without hitting repos.
class _SignedOutAccountNotifier extends AccountSettingsNotifier {
  @override
  Future<AccountSettingsState> build() async =>
      const AccountSettingsState(currentVersion: '2.0.3', loading: false);
}

void main() {
  useOfflineHttp();

  testWidgets('profil hub — signed out', (tester) async {
    await setGoldenSurface(tester);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          accountSettingsProvider.overrideWith(_SignedOutAccountNotifier.new),
        ],
        child: goldenApp(const AccountSettingsScreen()),
      ),
    );
    await loadGoldenFonts(tester);

    await expectLater(
      find.byType(AccountSettingsScreen),
      matchesGoldenFile('goldens/account_settings_screen.png'),
    );
  });
}
