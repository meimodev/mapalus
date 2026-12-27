import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

void main() {
  Future<void> show(WidgetTester tester, {required bool still}) =>
      tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(360, 800),
          builder: (_, _) => MaterialApp(
            theme: appDarkTheme,
            home: MediaQuery(
              data: MediaQueryData(
                size: const Size(360, 800),
                disableAnimations: still,
              ),
              child: const Column(
                children: [
                  MLoading(),
                  MSkeleton(width: 100),
                  SizedBox.square(
                    dimension: 80,
                    child: MSkeleton(
                      height: null,
                      child: Center(child: MLoading(size: 16)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

  testWidgets('moves while it is there', (tester) async {
    await show(tester, still: false);
    // Through a whole round, so every part of the way is drawn.
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.hasRunningAnimations, isTrue);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('holds still for who turned animations off', (tester) async {
    await show(tester, still: true);
    await tester.pumpAndSettle();
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('tells a screen reader', (tester) async {
    await show(tester, still: true);
    expect(find.bySemanticsLabel('Memuat'), findsNWidgets(2));
  });
}
