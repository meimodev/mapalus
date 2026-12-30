import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:super_admin/app/modules/driver_approval_screen.dart';
import 'package:super_admin/shared/admin_theme.dart';

final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9'
  'awAAAABJRU5ErkJggg==',
);

class _Drivers extends Fake implements DriverRepo {
  final decided = <(String, DriverStatus)>[];
  Object? refuse = const AppException('network');

  @override
  Stream<List<Driver>> watchDrivers({DriverStatus? status}) => Stream.value([
    Driver(
      id: 'kiki',
      name: 'Kiki',
      bank: 'BRI',
      accountNumber: '512301004567890',
      accountOwner: 'Kiki Rumondor',
      createdAt: DateTime(2026),
    ),
  ]);

  @override
  Future<Uint8List?> idPhoto(String id, IdPhoto photo) async {
    if (photo == IdPhoto.selfie) return null;
    if (refuse case final error?) throw error;
    return _png;
  }

  @override
  Future<Driver> setStatus(String id, DriverStatus status) async {
    decided.add((id, status));
    return Driver(id: id, name: 'Kiki', createdAt: DateTime(2026));
  }
}

void main() {
  Future<_Drivers> open(WidgetTester tester, Size window) async {
    tester.view.physicalSize = window;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final drivers = _Drivers();
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [driverRepoProvider.overrideWithValue(drivers)],
        child: MaterialApp(
          theme: adminDarkTheme,
          home: const Scaffold(body: DriverApprovalScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return drivers;
  }

  testWidgets('a decision can be made in a small window', (tester) async {
    final drivers = await open(tester, const Size(1000, 600));
    await tester.tap(find.text('Tolak'));
    await tester.pumpAndSettle();
    expect(drivers.decided, [('kiki', DriverStatus.suspended)]);
  });

  testWidgets('a photo that failed to load is not a missing one', (
    tester,
  ) async {
    final drivers = await open(tester, const Size(1400, 1000));
    expect(find.text('Tidak ada foto'), findsOneWidget); // the selfie
    expect(find.text('BRI 512301004567890 a.n. Kiki Rumondor'), findsOneWidget);
    expect(find.textContaining('Nama rekening berbeda'), findsOneWidget);

    drivers.refuse = null;
    await tester.tap(find.text('Gagal memuat, coba lagi'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('KTP, perbesar'));
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsOneWidget);
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Setujui'));
    await tester.pumpAndSettle();
    expect(drivers.decided, [('kiki', DriverStatus.approved)]);
  });
}
