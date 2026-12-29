import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mapalus_flutter_commons/providers.dart';
import 'package:mapalus_flutter_commons/repos/repos.dart';
import 'package:mapalus_flutter_commons/services/services.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';
import 'package:mapalus_flutter_commons/signing/sign_in_screen.dart';
import 'package:mapalus_flutter_commons/widgets/widgets.dart';

import 'support/fake_login.dart';

/// Taps through both ways to sign in, on the smallest phone we support.
void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  late FakeDb db;
  late FakeFirebaseAuth firebase;
  late ProviderContainer container;

  /// Called inside each test, so that its fake clock also runs the login's streams.
  void signedOut() {
    final logger = LoggingService(
      minimumLevel: LogLevel.error,
    ).logger(LogCategory.auth);
    db = FakeDb()..profile = () async => [];
    firebase = FakeFirebaseAuth();
    final auth = AuthRepo(firebase, db, logger: logger);
    final users = UserRepo(
      db,
      auth,
      FakeLocalStorage(),
      FakeOnlineStorage(),
      logger: logger,
    );
    container = ProviderContainer(
      overrides: [
        authRepoProvider.overrideWithValue(auth),
        userRepoProvider.overrideWithValue(users),
      ],
    );
    addTearDown(() {
      container.dispose();
      users.dispose();
      auth.dispose();
    });
  }

  // Not pumpAndSettle: the code field's cursor never stops blinking.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  Future<void> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: ScreenUtilInit(
          designSize: const Size(360, 800),
          builder: (_, _) => MaterialApp(
            theme: appDarkTheme,
            home: const SignInScreen(title: 'Masuk ke Mapalus'),
          ),
        ),
      ),
    );
    await settle(tester);
  }

  Finder field(String label) => find.descendant(
    of: find.widgetWithText(MField, label),
    matching: find.byType(EditableText),
  );
  Future<void> tap(WidgetTester tester, String label) async {
    await tester.ensureVisible(find.text(label));
    await tester.tap(find.text(label));
    await settle(tester);
  }

  testWidgets('by phone, someone new only gives a name', (tester) async {
    signedOut();
    firebase.phoneOwner = FakeFirebaseUser(
      'budi',
      phoneNumber: '+628123456789',
    );
    await open(tester);

    await tap(tester, 'Kirim kode OTP');
    expect(find.text('Masuk ke Mapalus'), findsOneWidget, reason: 'no number');

    await tester.enterText(field('Nomor telepon'), '08123456789');
    await tester.pump();
    await tap(tester, 'Kirim kode OTP');
    expect(find.textContaining('+628123456789'), findsOneWidget);

    await tester.enterText(find.byType(EditableText).last, '000000');
    await settle(tester);
    expect(find.textContaining('Kode OTP salah'), findsOneWidget);

    await tester.enterText(find.byType(EditableText).last, '123456');
    await settle(tester);
    expect(find.text('Hampir selesai'), findsOneWidget);
    expect(field('Nomor telepon yang bisa dihubungi'), findsNothing);

    await tester.enterText(field('Nama'), 'Budi');
    await tester.pump();
    await tester.tap(find.text('Daftar & masuk'));
    await tester.pump();
    await tester.pump();
    expect(container.read(currentUserProvider)?.name, 'Budi');
    container.read(authRepoProvider).dispose();
  });

  testWidgets('the terms and the privacy policy open from sign-in', (
    tester,
  ) async {
    signedOut();
    final opened = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/url_launcher'),
      (call) async {
        opened.add((call.arguments as Map)['url']);
        return true;
      },
    );
    await open(tester);

    final terms = find.textContaining('kamu menyetujui', findRichText: true);
    await tester.ensureVisible(terms);
    await tester.tapOnText(find.textRange.ofSubstring('Syarat Layanan'));
    await tester.tapOnText(find.textRange.ofSubstring('Kebijakan Privasi'));
    await settle(tester);
    expect(opened, ['https://activid.id/terms', 'https://activid.id/privacy']);
    container.read(authRepoProvider).dispose();
  });

  testWidgets('by email, someone new verifies it and gives a phone number', (
    tester,
  ) async {
    signedOut();
    final siti = firebase.emailOwner = FakeFirebaseUser(
      'siti',
      email: 'siti@example.com',
    );
    await open(tester);
    await tap(tester, 'Masuk dengan email');

    await tester.enterText(field('Email'), 'siti@example.com');
    await tester.enterText(field('Kata sandi'), 'salah');
    await tester.pump();
    await tap(tester, 'Masuk');
    expect(find.text('Email atau kata sandi salah'), findsOneWidget);

    await tap(tester, 'Belum punya akun? Daftar');
    expect(find.text('Email atau kata sandi salah'), findsNothing);
    await tester.enterText(field('Kata sandi'), 'rahasia1');
    await tester.pump();
    await tap(tester, 'Daftar');
    expect(find.text('Cek email kamu'), findsOneWidget);
    expect(siti.verificationMails, 1);

    await tap(tester, 'Sudah saya buka');
    expect(find.textContaining('Verifikasi nomor HP'), findsOneWidget);
    siti.opensEmailLink = true;
    await tap(tester, 'Sudah saya buka');

    await tester.enterText(field('Nama'), 'Siti');
    await tester.enterText(
      field('Nomor telepon yang bisa dihubungi'),
      '08123456789',
    );
    await tester.pump();
    await tester.tap(find.text('Daftar & masuk'));
    await tester.pump();
    await tester.pump();
    expect(container.read(currentUserProvider)?.name, 'Siti');
    container.read(authRepoProvider).dispose();
  });

  testWidgets('back on a later step signs out and starts over', (tester) async {
    signedOut();
    firebase.emailOwner = FakeFirebaseUser('siti', email: 'siti@example.com');
    await open(tester);
    await tap(tester, 'Masuk dengan email');
    await tester.enterText(field('Email'), 'siti@example.com');
    await tester.enterText(field('Kata sandi'), 'rahasia1');
    await tester.pump();
    await tap(tester, 'Masuk');
    expect(find.text('Cek email kamu'), findsOneWidget);

    await tester.tap(find.byTooltip('Kembali'));
    await settle(tester);
    expect(find.text('Masuk ke Mapalus'), findsOneWidget);
    expect(firebase.currentUser, isNull);
  });
}
