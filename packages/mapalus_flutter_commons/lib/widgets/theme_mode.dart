import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/providers.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';
import 'package:mapalus_flutter_commons/widgets/mapalus_ds/mapalus_ds.dart';

extension ThemeModeLabel on ThemeMode {
  String get label => switch (this) {
    ThemeMode.system => 'Ikuti sistem',
    ThemeMode.light => 'Terang',
    ThemeMode.dark => 'Gelap',
  };
}

/// Goes around every screen of the phone apps; for `MaterialApp.builder`.
Widget phoneAppBuilder(BuildContext context, Widget? child) =>
    // Screens without an app bar do not color the clock and battery themselves.
    AnnotatedRegion<SystemUiOverlayStyle>(
      value: Theme.of(context).appBarTheme.systemOverlayStyle!,
      // Larger than this, the layouts no longer fit.
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
        child: child!,
      ),
    );

/// Lets the user choose light or dark. The app changes at once, and the sheet closes.
Future<void> showThemeModeSheet(BuildContext context) => showMSheet<void>(
  context: context,
  builder: (context) => Consumer(
    builder: (context, ref, _) => RadioGroup<ThemeMode>(
      groupValue: ref.watch(currentThemeModeProvider),
      onChanged: (mode) {
        ref.read(currentThemeModeProvider.notifier).choose(mode!);
        Navigator.of(context).pop();
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const MSheetHeader(title: 'Tampilan'),
          for (final mode in ThemeMode.values)
            RadioListTile(
              value: mode,
              title: Text(mode.label, style: context.text.bodyMedium),
            ),
          Gap.h16,
        ],
      ),
    ),
  ),
);
