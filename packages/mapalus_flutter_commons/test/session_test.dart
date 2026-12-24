import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapalus_flutter_commons/models/models.dart';
import 'package:mapalus_flutter_commons/providers.dart';
import 'package:mapalus_flutter_commons/repos/repos.dart';
import 'package:mapalus_flutter_commons/services/services.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';
import 'package:mapalus_flutter_commons/signing/sign_in_controller.dart';

import 'support/fake_login.dart';

void main() {
  late FakeDb db;
  late FakeFirebaseAuth firebase;
  late FakeLocalStorage local;
  late AuthRepo auth;
  late UserRepo users;
  final logger = LoggingService(
    minimumLevel: LogLevel.error,
  ).logger(LogCategory.auth);

  setUp(() {
    db = FakeDb();
    firebase = FakeFirebaseAuth();
    local = FakeLocalStorage();
    auth = AuthRepo(firebase, db, logger: logger);
    users = UserRepo(db, auth, local, logger: logger);
  });
  tearDown(() {
    users.dispose();
    auth.dispose();
  });

  Future<Session> settled() => users.sessionStream.firstWhere(
    (s) => s.status != SessionStatus.loading && s.status != SessionStatus.guest,
  );
  final budi = UserApp.fromJson(budiRow);

  group('database access', () {
    test('a new account gets its role before the profile is read', () async {
      final user = FakeFirebaseUser(
        'budi',
        phoneNumber: '+62812',
        hasRole: false,
      );
      db.onSetRole = () => user.hasRole = true;
      final session = settled();
      firebase.signInAs(user);
      expect((await session).status, SessionStatus.signedIn);
      expect(db.calls, ['set-role', 'refreshLiveLogin', 'claim_profile']);
      expect(user.refreshes, 1);
    });

    test('without the role, nothing is read as a guest by mistake', () async {
      final session = settled();
      firebase.signInAs(
        FakeFirebaseUser('budi', phoneNumber: '+62812', hasRole: false),
      );
      expect((await session).status, SessionStatus.failed);
      expect(users.session.error!.code, 'login_failed');
      expect(db.calls, isNot(contains('claim_profile')));
    });

    testWidgets('live data gets a new token before the old one expires', (
      tester,
    ) async {
      final user = FakeFirebaseUser('budi', phoneNumber: '+62812');
      firebase.currentUser = user;
      await auth.openDatabaseAccess();
      expect(user.refreshes, 0);
      await tester.pump(const Duration(minutes: 54));
      expect(user.refreshes, 0);
      await tester.pump(const Duration(minutes: 2));
      expect(user.refreshes, 1);
      expect(db.calls.where((c) => c == 'refreshLiveLogin'), hasLength(2));
      await tester.pump(const Duration(minutes: 56));
      expect(user.refreshes, 2);
      auth.dispose();
    });
  });

  group('session', () {
    test('offline, the person already known here stays signed in', () async {
      local.user = budi;
      db.profile = () async => throw const AppException('network');
      final session = settled();
      firebase.signInAs(FakeFirebaseUser('budi', phoneNumber: '+62812'));
      expect((await session).status, SessionStatus.failed);
      expect(users.signedUserOrNull, budi);

      db.profile = () async => [budiRow];
      await users.reload();
      expect(users.session.status, SessionStatus.signedIn);
    });

    test('another person never sees the previous one', () async {
      local.user = budi;
      db.profile = () async => throw const AppException('network');
      final session = settled();
      firebase.signInAs(FakeFirebaseUser('siti', phoneNumber: '+62813'));
      await session;
      expect(users.signedUserOrNull, isNull);
    });

    test('an answer that arrives after signing out is dropped', () async {
      final answer = Completer<Object?>();
      db.profile = () => answer.future;
      firebase.signInAs(FakeFirebaseUser('budi', phoneNumber: '+62812'));
      await pumpEventQueue();
      await users.signOut();
      await pumpEventQueue();
      answer.complete([budiRow]);
      await pumpEventQueue();
      expect(users.session.status, SessionStatus.guest);
      expect(local.user, isNull);
      expect(db.calls, contains('closeLiveStreams'));
    });
  });

  (SignInController, SignInState Function(), ProviderContainer) signIn() {
    final container = ProviderContainer(
      overrides: [
        authRepoProvider.overrideWithValue(auth),
        userRepoProvider.overrideWithValue(users),
      ],
    );
    addTearDown(container.dispose);
    container.listen(signInControllerProvider, (_, _) {});
    return (
      container.read(signInControllerProvider.notifier),
      () => container.read(signInControllerProvider),
      container,
    );
  }

  test('phone: failed SMS, wrong code, right code', () async {
    final (controller, state, _) = signIn();
    await pumpEventQueue();
    firebase.phoneOwner = FakeFirebaseUser(
      'budi',
      phoneNumber: '+6281234567890',
    );

    await controller.sendCode('0899 9999 999');
    expect(state().step, SignInStep.contact);
    expect(state().error, contains('Terlalu banyak'));

    await controller.sendCode('0812 3456 7890');
    expect(state().step, SignInStep.code);
    await controller.confirmCode('000000');
    expect(state().step, SignInStep.code);
    expect(state().error, contains('Kode OTP salah'));
    await controller.confirmCode('123456');
    await pumpEventQueue();
    expect(state().step, SignInStep.done);
  });

  test('phone: Android reads the code itself', () async {
    final (controller, state, _) = signIn();
    await pumpEventQueue();
    firebase
      ..phoneOwner = FakeFirebaseUser('budi', phoneNumber: '+6281234567890')
      ..readsCodeItself = true;
    await controller.sendCode('081234567890');
    await pumpEventQueue();
    expect(state().step, SignInStep.done);
  });

  test('sign-in steps, from guest to registered', () async {
    final (controller, state, container) = signIn();
    await pumpEventQueue();
    expect(state().step, SignInStep.contact);

    await controller.sendCode('123');
    expect(state().error, 'Nomor HP tidak valid');
    expect(state().busy, isFalse);

    db.profile = () async => const <Object>[];
    final login = FakeFirebaseUser('budi', email: 'budi@example.com');
    firebase.signInAs(login);
    await pumpEventQueue();
    expect(state().step, SignInStep.verifyEmail);

    await controller.checkEmail();
    expect(state().step, SignInStep.verifyEmail);
    expect(state().error, contains('Verifikasi'));

    login.opensEmailLink = true;
    final answer = Completer<Object?>();
    db.profile = () => answer.future;
    final checking = controller.checkEmail();
    await pumpEventQueue();
    expect(state().busy, isTrue);
    expect(state().step, SignInStep.verifyEmail, reason: 'no flash back');
    answer.complete(const <Object>[]);
    await checking;
    await pumpEventQueue();
    expect(state().step, SignInStep.register);
    expect(state().error, isEmpty);

    await controller.register('Budi');
    expect(state().error, 'Nomor HP tidak valid');
    await controller.register('Budi', phone: '081234567890');
    await pumpEventQueue();
    expect(state().step, SignInStep.done);
    expect(container.read(currentUserProvider)?.name, 'Budi');

    await controller.startOver();
    await pumpEventQueue();
    expect(state().step, SignInStep.contact);
    expect(container.read(currentUserProvider), isNull);
  });

  test('times keep their moment, birthdays keep their day', () {
    const time = TimestampToDateTimeConverter();
    final noon = DateTime(2026, 12, 24, 12);
    expect(time.toJson(noon), endsWith('Z'));
    expect(time.fromJson(time.toJson(noon)), noon);
    const date = DateOnlyConverter();
    expect(date.toJson(DateTime(1995, 8, 17)), '1995-08-17');
    expect(date.fromJson('1995-08-17'), DateTime(1995, 8, 17));
  });
}
