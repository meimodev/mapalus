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
  late FakeGoogle google;
  late ProviderContainer container;
  String? simNumber;
  late DateTime time;

  /// Called inside each test, so that its fake clock also runs the login's streams.
  void signedOut() {
    simNumber = null;
    final logger = LoggingService(
      minimumLevel: LogLevel.error,
    ).logger(LogCategory.auth);
    db = FakeDb()..profile = () async => [];
    firebase = FakeFirebaseAuth();
    google = FakeGoogle();
    time = DateTime(2026, 12, 31, 10);
    final local = FakeLocalStorage();
    final auth = AuthRepo(
      firebase,
      db,
      local,
      logger: logger,
      google: google,
      now: () => time,
    );
    final users = UserRepo(
      db,
      auth,
      local,
      FakeOnlineStorage(),
      logger: logger,
    );
    container = ProviderContainer(
      overrides: [
        authRepoProvider.overrideWithValue(auth),
        userRepoProvider.overrideWithValue(users),
        pickSimNumberProvider.overrideWithValue(() async => simNumber),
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
            home: const SignInScreen(
              title: 'Masuk ke Mapalus',
              asksSimNumber: true,
            ),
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

    expect(find.textContaining('Kirim lagi dalam 60 detik'), findsOneWidget);
    time = time.add(const Duration(seconds: 60));
    await settle(tester);
    await tap(tester, 'Tidak terima kode? Kirim ulang');
    expect(find.textContaining('Kirim lagi dalam 60 detik'), findsOneWidget);

    await tester.enterText(find.byType(EditableText).last, '123456');
    await settle(tester);
    expect(find.text('Hampir selesai'), findsOneWidget);

    await tester.enterText(field('Nama'), 'Budi');
    await tester.pump();
    await tester.tap(find.text('Daftar & masuk'));
    await tester.pump();
    await tester.pump();
    expect(container.read(currentUserProvider)?.name, 'Budi');
    container.read(authRepoProvider).dispose();
  });

  testWidgets('the terms, the privacy policy and help open from sign-in', (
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

    final lost = find.text('Nomor lama tidak aktif?');
    await tester.ensureVisible(lost);
    await tester.tap(lost);
    await settle(tester);
    expect(find.textContaining('masuk dengan Google lalu'), findsOneWidget);
    expect(opened, hasLength(2), reason: 'first what they can do themselves');
    await tester.tap(find.text('Hubungi kami'));
    await settle(tester);
    expect(opened.last, AppRepo.contactUrl.toString());
    container.read(authRepoProvider).dispose();
  });

  testWidgets('with Google, someone new only gives a name', (tester) async {
    signedOut();
    firebase.googleOwners['siti-token'] = FakeFirebaseUser(
      'siti',
      email: 'siti@gmail.com',
      emailVerified: true,
    );
    await open(tester);

    await tap(tester, 'Masuk dengan Google');
    expect(find.textContaining('ditutup'), findsOneWidget);
    expect(
      tester.widget<MField>(find.widgetWithText(MField, 'Nomor telepon')).error,
      isEmpty,
      reason: 'it is not about the phone number',
    );

    google.picks = 'siti-token';
    await tap(tester, 'Masuk dengan Google');
    expect(find.text('Hampir selesai'), findsOneWidget);
    expect(find.textContaining('kode SMS'), findsOneWidget);
    expect(
      find.text('Pakai nomor SIM'),
      findsNothing,
      reason: 'this phone cannot tell',
    );

    await tester.enterText(field('Nama'), 'Siti');
    await tester.pump();
    await tester.tap(find.text('Daftar & masuk'));
    await tester.pump();
    await tester.pump();
    expect(container.read(currentUserProvider)?.name, 'Siti');
    container.read(authRepoProvider).dispose();
  });

  testWidgets('with Google, the number of the SIM is confirmed or not', (
    tester,
  ) async {
    signedOut();
    firebase.googleOwners['siti-token'] = FakeFirebaseUser(
      'siti',
      email: 'siti@gmail.com',
      emailVerified: true,
    );
    google.picks = 'siti-token';
    simNumber = '+628123456789';
    await open(tester);
    await tap(tester, 'Masuk dengan Google');
    expect(find.text('+628123456789'), findsOneWidget);
    expect(find.textContaining('Sudah benar?'), findsOneWidget);

    await tap(tester, 'Pakai nomor lain');
    expect(find.text('+628123456789'), findsNothing);
    expect(find.textContaining('kode SMS'), findsOneWidget);

    await tap(tester, 'Pakai nomor SIM');
    await tester.enterText(field('Nama'), 'Siti');
    await tester.pump();
    await tap(tester, 'Daftar & masuk');
    expect(db.registered, {'p_name': 'Siti', 'p_phone': '+628123456789'});
    container.read(authRepoProvider).dispose();
  });

  test('the number of a SIM: only an Indonesian one', () async {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    const channel = BasicMessageChannel<Object?>(
      'dev.flutter.pigeon.smart_auth.SmartAuthApi.requestPhoneNumberHint',
      StandardMessageCodec(),
    );
    addTearDown(
      () => messenger.setMockDecodedMessageHandler<Object?>(channel, null),
    );
    final container = ProviderContainer();
    addTearDown(container.dispose);
    for (final (sim, number) in [
      ('+628123456789', '+628123456789'),
      ('08123456789', '+628123456789'),
      ('+819012345678', ''),
    ]) {
      messenger.setMockDecodedMessageHandler<Object?>(
        channel,
        (_) async => [sim],
      );
      expect(await container.read(pickSimNumberProvider)(), number);
    }
    messenger.setMockDecodedMessageHandler<Object?>(
      channel,
      (_) async => ['Exception', 'No phone number is found', null],
    );
    expect(await container.read(pickSimNumberProvider)(), isNull);
  });

  testWidgets('back on a later step signs out and starts over', (tester) async {
    signedOut();
    firebase.googleOwners['siti-token'] = FakeFirebaseUser(
      'siti',
      email: 'siti@gmail.com',
    );
    google.picks = 'siti-token';
    await open(tester);
    await tap(tester, 'Masuk dengan Google');
    expect(find.text('Hampir selesai'), findsOneWidget);

    await tester.tap(find.byTooltip('Kembali'));
    await settle(tester);
    expect(find.text('Masuk ke Mapalus'), findsOneWidget);
    expect(firebase.currentUser, isNull);
  });
}
