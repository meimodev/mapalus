import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapalus/app/modules/account_settings/account_settings_state.dart';
import 'package:mapalus/app/modules/modules.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_flutter_commons/testing.dart';

import 'golden_harness.dart';

/// Stand-in for the profil notifier: signed-out, fixed version
/// string — renders the full hub (profile card + Akun/Bantuan groups) without
/// hitting repos.
class _SignedOutAccountNotifier extends AccountSettingsNotifier {
  @override
  Future<AccountSettingsState> build() async =>
      const AccountSettingsState(currentVersion: '2.0.3');
}

/// Signed-out (Tamu), without constructing repos / hitting Firebase.
class _SignedOutSession extends CurrentSession {
  @override
  Session build() => const Session(SessionStatus.guest);
}

void main() {
  useOfflineHttp();

  testWidgets('profil hub — signed out', (tester) async {
    await setGoldenSurface(tester);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          accountSettingsProvider.overrideWith(_SignedOutAccountNotifier.new),
          currentSessionProvider.overrideWith(_SignedOutSession.new),
        ],
        child: goldenApp(const AccountSettingsScreen()),
      ),
    );
    await loadGoldenFonts(tester);

    await expectGoldens(
      tester,
      find.byType(AccountSettingsScreen),
      'goldens/account_settings_screen',
    );
  });
}
