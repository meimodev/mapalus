import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

void main() {
  testWidgets('a sheet ends above the buttons of the phone', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 800);
    tester.view.padding = const FakeViewPadding(bottom: 48);
    tester.view.viewPadding = const FakeViewPadding(bottom: 48);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(360, 800),
        builder: (_, _) => MaterialApp(
          theme: appDarkTheme,
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => showMSheet<void>(
                context: context,
                builder: (_) =>
                    const SizedBox(height: 100, child: Placeholder()),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(tester.getBottomLeft(find.byType(Placeholder)).dy, 800 - 48);
  });
}
