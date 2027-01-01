import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mapalus_flutter_commons/providers.dart';
import 'package:mapalus_flutter_commons/repos/repos.dart';
import 'package:mapalus_flutter_commons/services/services.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';
import 'package:mapalus_flutter_commons/signing/link_phone_sheet.dart';
import 'package:mapalus_flutter_commons/widgets/widgets.dart';

import 'support/fake_login.dart';

/// A Google login adds a phone number, on the smallest phone we support.
void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  const number = '+628123456789';
  late FakeDb db;
  late FakeFirebaseAuth firebase;
  late FakeFirebaseUser siti;
  late AuthRepo auth;
  late UserRepo users;
  bool? answer;
  late DateTime time;

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  Future<void> tap(WidgetTester tester, String label) async {
    await tester.ensureVisible(find.text(label));
    await tester.tap(find.text(label));
    await settle(tester);
  }

  Finder field(String label) => find.descendant(
    of: find.widgetWithText(MField, label),
    matching: find.byType(EditableText),
  );

  /// Opens the sheet for someone who signed in with Google.
  Future<void> open(
    WidgetTester tester, {
    String phone = '',
    String replaces = '',
  }) async {
    answer = null;
    final logger = LoggingService(
      minimumLevel: LogLevel.error,
    ).logger(LogCategory.auth);
    db = FakeDb()
      ..profile = () async => [
        {'id': 'siti', 'name': 'Siti', 'phone': phone},
      ];
    siti = FakeFirebaseUser(
      'siti',
      email: 'siti@gmail.com',
      phoneNumber: replaces.isEmpty ? null : replaces,
    )..smsPhone = number;
    firebase = FakeFirebaseAuth()
      ..currentUser = siti
      ..phoneOwner = FakeFirebaseUser('sms', phoneNumber: number);
    time = DateTime(2026, 12, 31, 10);
    final local = FakeLocalStorage();
    auth = AuthRepo(firebase, db, local, logger: logger, now: () => time);
    users = UserRepo(db, auth, local, FakeOnlineStorage(), logger: logger);
    addTearDown(users.dispose);
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepoProvider.overrideWithValue(auth),
          userRepoProvider.overrideWithValue(users),
        ],
        child: ScreenUtilInit(
          designSize: const Size(360, 800),
          builder: (_, _) => MaterialApp(
            theme: appDarkTheme,
            home: Builder(
              builder: (context) => TextButton(
                onPressed: () async => answer = await showLinkPhoneSheet(
                  context,
                  reason: 'Uji',
                  replaces: replaces,
                ),
                child: const Text('buka'),
              ),
            ),
          ),
        ),
      ),
    );
    await settle(tester);
    await tap(tester, 'buka');
    if (phone.isEmpty) {
      await tester.enterText(field('Nomor HP'), '08123456789');
      await tester.pump();
    }
  }

  testWidgets('a wrong code, another try, then the right one', (tester) async {
    await open(tester);
    await tap(tester, 'Kirim kode OTP');
    await tester.enterText(field('Kode OTP'), '000000');
    await tester.pump();
    await tap(tester, 'Verifikasi');
    expect(find.textContaining('Kode OTP salah'), findsOneWidget);
    expect(answer, isNull);

    await tap(tester, 'Ubah nomor');
    expect(field('Kode OTP'), findsNothing);
    expect(find.text('Kirim kode OTP'), findsNothing);
    expect(find.text('Kirim lagi dalam 60 detik'), findsOneWidget);
    time = time.add(const Duration(seconds: 60));
    await settle(tester);
    await tap(tester, 'Kirim kode OTP');

    time = time.add(const Duration(seconds: 60));
    await settle(tester);
    await tap(tester, 'Kirim ulang kode');
    expect(find.text('Kirim lagi dalam 60 detik'), findsOneWidget);
    await tester.enterText(field('Kode OTP'), '123456');
    await tester.pump();
    final claims = db.calls.where((call) => call == 'claim_profile').length;
    await tap(tester, 'Verifikasi');
    expect(answer, isTrue);
    expect(users.session.account?.phone, number);
    expect(
      db.calls.where((call) => call == 'claim_profile'),
      hasLength(claims + 1),
      reason: 'the profile gets the number',
    );
    auth.dispose();
  });

  testWidgets('a known number is filled in after the +62', (tester) async {
    await open(tester, phone: number);
    expect(find.text('+62'), findsOneWidget);
    expect(find.text('812 3456 789'), findsOneWidget);
    await tap(tester, 'Kirim kode OTP');
    expect(field('Kode OTP'), findsOneWidget);
    auth.dispose();
  });

  testWidgets('Android reads the code while it is awaited', (tester) async {
    await open(tester);
    await tap(tester, 'Kirim kode OTP');
    expect(answer, isNull);
    firebase.readCodeLater!();
    await settle(tester);
    expect(answer, isTrue);
    expect(users.session.account?.phone, number);
    auth.dispose();
  });

  testWidgets('verified on another phone meanwhile: no SMS', (tester) async {
    await open(tester);
    siti.phoneElsewhere = number;
    await tap(tester, 'Kirim kode OTP');
    expect(firebase.readCodeLater, isNull);
    expect(answer, isTrue);
    auth.dispose();
  });

  testWidgets('no connection right after: the number still counts', (
    tester,
  ) async {
    await open(tester);
    await tap(tester, 'Kirim kode OTP');
    db.profile = () async => throw const AppException('network');
    await tester.enterText(field('Kode OTP'), '123456');
    await tester.pump();
    await tap(tester, 'Verifikasi');
    expect(answer, isTrue);
    expect(users.session.account?.phone, number);
    users.dispose();
    auth.dispose();
  });

  group('another number', () {
    const old = '+628111111111';

    Future<void> type(WidgetTester tester, String label, String text) async {
      await tester.enterText(field(label), text);
      await tester.pump();
    }

    Future<void> openOld(WidgetTester tester) async {
      await open(tester, phone: old, replaces: old);
      expect(find.text('Ganti nomor HP'), findsOneWidget);
      expect(find.text('811 1111 111'), findsNothing);
    }

    testWidgets('replaces the old one after its code', (tester) async {
      await openOld(tester);
      await type(tester, 'Nomor HP baru', '08111111111');
      await tap(tester, 'Kirim kode OTP');
      expect(field('Kode OTP'), findsNothing, reason: 'it is the same one');

      await type(tester, 'Nomor HP baru', '08123456789');
      await tap(tester, 'Kirim kode OTP');
      expect(answer, isNull, reason: 'having a number is not enough');
      await type(tester, 'Kode OTP', '000000');
      await tap(tester, 'Verifikasi');
      expect(siti.phoneNumber, old);
      await type(tester, 'Kode OTP', '123456');
      await tap(tester, 'Verifikasi');
      expect(answer, isTrue);
      expect(users.session.account?.phone, number);
      expect(siti.refreshes, greaterThan(0), reason: 'the login has it too');
      auth.dispose();
    });

    testWidgets('not one of another account', (tester) async {
      await openOld(tester);
      siti.smsPhoneTaken = true;
      await type(tester, 'Nomor HP baru', '08123456789');
      await tap(tester, 'Kirim kode OTP');
      await type(tester, 'Kode OTP', '123456');
      await tap(tester, 'Verifikasi');
      expect(find.textContaining('sudah punya akun'), findsOneWidget);
      expect((answer, siti.phoneNumber), (null, old));
      auth.dispose();
    });

    testWidgets('Android reads the code', (tester) async {
      await openOld(tester);
      await type(tester, 'Nomor HP baru', '08123456789');
      await tap(tester, 'Kirim kode OTP');
      firebase.readCodeLater!();
      await settle(tester);
      expect((answer, siti.phoneNumber), (true, number));
      auth.dispose();
    });
  });

  testWidgets('closing it is a no', (tester) async {
    await open(tester);
    await tester.tapAt(const Offset(10, 10));
    await settle(tester);
    expect(answer, isFalse);
    auth.dispose();
  });
}
