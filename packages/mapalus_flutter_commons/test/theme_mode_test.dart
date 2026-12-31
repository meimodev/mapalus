import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

import 'support/fake_login.dart';

void main() {
  test('the choice survives a restart and a logout', () async {
    for (final name in [
      HiveKeys.boxProductOrders,
      HiveKeys.boxNote,
      HiveKeys.boxUserApp,
      HiveKeys.boxPartner,
      HiveKeys.boxTheme,
      HiveKeys.boxSentCodes,
    ]) {
      await Hive.openBox<String>(name, bytes: Uint8List(0)); // in memory
    }
    addTearDown(Hive.close);

    final first = ProviderContainer.test();
    expect(first.read(currentThemeModeProvider), ThemeMode.system);
    await first.read(currentThemeModeProvider.notifier).choose(ThemeMode.light);
    expect(first.read(currentThemeModeProvider), ThemeMode.light);

    // What a logout clears; see UserRepo and LocalStorageService.
    final storage = first.read(localStorageServiceProvider);
    final sent = [DateTime(2026, 12, 31, 10), DateTime(2026, 12, 31, 11)];
    await storage.saveSentCodes(sent);
    await storage.deleteUser();
    await storage.deletePartner();
    storage.deleteProductOrders();
    storage.deleteNote();

    final restarted = ProviderContainer.test();
    expect(restarted.read(currentThemeModeProvider), ThemeMode.light);
    final again = restarted.read(localStorageServiceProvider);
    expect(again.readSentCodes(), sent, reason: 'or a restart sends more SMS');
  });

  testWidgets('an open sheet, the page and the clock follow the choice', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 800);
    tester.view.padding = const FakeViewPadding(top: 40);
    tester.view.viewPadding = const FakeViewPadding(top: 40);
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    final storage = FakeLocalStorage();
    late BuildContext page;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [localStorageServiceProvider.overrideWithValue(storage)],
        child: ScreenUtilInit(
          designSize: const Size(360, 800),
          builder: (_, _) => Consumer(
            builder: (_, ref, _) => MaterialApp(
              theme: appLightTheme,
              darkTheme: appDarkTheme,
              themeMode: ref.watch(currentThemeModeProvider),
              builder: phoneAppBuilder,
              home: ScreenWrapper(
                child: Builder(
                  builder: (context) {
                    page = context;
                    return const SizedBox();
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );

    void expectColors(AppColors colors, Brightness icons) {
      expect(page.colors.canvas, colors.canvas);
      final strip = tester.widget<ColoredBox>(
        find
            .descendant(
              of: find.byType(ScreenWrapper),
              matching: find.byType(ColoredBox),
            )
            .first,
      );
      expect(strip.color, colors.canvas);
      expect(SystemChrome.latestStyle!.statusBarIconBrightness, icons);
    }

    // The phone is dark, and nothing was chosen yet.
    expectColors(AppColors.dark, Brightness.light);

    showThemeModeSheet(page).ignore();
    await tester.pumpAndSettle();
    final sheet = tester.element(find.text('Tampilan'));
    expect(sheet.colors.inkHi, AppColors.dark.inkHi);

    // The phone changes while the sheet is open.
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(find.text('Tampilan')).style!.color,
      AppColors.light.inkHi,
    );
    expectColors(AppColors.light, Brightness.dark);

    await tester.tap(find.text('Gelap'));
    await tester.pumpAndSettle();
    expect(find.text('Tampilan'), findsNothing);
    expect(storage.themeMode, ThemeMode.dark);
    expectColors(AppColors.dark, Brightness.light);
  });
}
