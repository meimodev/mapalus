import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:super_admin/app/modules/partners_screen.dart';
import 'package:super_admin/shared/admin_theme.dart';

final _shops = [
  for (var i = 100; i < 220; i++)
    Partner(id: '$i', name: 'Toko $i', phone: '+62$i'),
];

/// Answers like the database: searched, then cut off.
class _Partners extends Fake implements PartnerRepo {
  final asked = <(String, int)>[];

  @override
  Stream<List<Partner>> watchPartnersByName({
    String search = '',
    required int limit,
  }) async* {
    asked.add((search, limit));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    yield _shops.where((p) => p.name.contains(search)).take(limit).toList();
  }

  @override
  Stream<Partner?> watchPartner(String partnerId) =>
      Stream.value(_shops.firstWhere((p) => p.id == partnerId));
}

void main() {
  testWidgets('a long list loads in parts, and search covers all of it', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final partners = _Partners();
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [partnerRepoProvider.overrideWithValue(partners)],
        child: MaterialApp(
          theme: adminDarkTheme,
          home: const Scaffold(body: PartnersScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpAndSettle();
    expect(partners.asked, [('', 51)]);

    final list = find.descendant(
      of: find.byType(ListView),
      matching: find.byType(Scrollable),
    );
    Future<void> scrollTo(String text) =>
        tester.scrollUntilVisible(find.text(text), 400, scrollable: list);

    await scrollTo('Muat lagi');
    expect(find.text('Toko 149'), findsOneWidget);
    expect(find.text('Toko 150'), findsNothing);
    await tester.tap(find.text('Muat lagi'));
    await tester.pump();
    // The rows stay, in the same place, while the next ones load.
    expect(find.text('Memuat…'), findsOneWidget);
    expect(find.text('Toko 149'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpAndSettle();
    expect(find.text('Toko 150'), findsOneWidget);

    await scrollTo('Muat lagi');
    await tester.tap(find.text('Muat lagi'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpAndSettle();
    await scrollTo('Toko 219');
    expect(find.text('Muat lagi'), findsNothing); // that was the last one

    // A shop that is open for editing stays open when the search leaves it out.
    await tester.tap(find.text('Toko 219'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Belum disimpan');
    partners.asked.clear();
    for (final typed in ['T', 'To', 'Toko 20']) {
      await tester.enterText(find.byType(TextField).first, typed);
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpAndSettle();
    expect(partners.asked, [('Toko 20', 51)]); // once, after the typing
    expect(find.text('Toko 200'), findsOneWidget);
    expect(find.text('Toko 199'), findsNothing);
    expect(find.text('Belum disimpan'), findsOneWidget);
  });
}
