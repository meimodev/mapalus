import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart'
    show FirebaseAuthException, GoogleAuthProvider;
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

  /// A widget test calls it again, so that its fake clock also runs the login's timers.
  void start() {
    db = FakeDb();
    firebase = FakeFirebaseAuth();
    local = FakeLocalStorage();
    auth = AuthRepo(firebase, db, local, logger: logger);
    users = UserRepo(
      db,
      auth,
      local,
      FakeOnlineStorage(db.calls),
      logger: logger,
    );
  }

  setUp(start);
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

    testWidgets('it tries again by itself until the connection is back', (
      tester,
    ) async {
      users.dispose();
      auth.dispose();
      start();
      local.user = budi;
      db.profile = () async => throw const AppException('network');
      firebase.signInAs(FakeFirebaseUser('budi', phoneNumber: '+62812'));
      await tester.pump();
      expect(users.session.status, SessionStatus.failed);
      await tester.pump(const Duration(seconds: 16));
      expect(users.session.status, SessionStatus.failed);

      db.profile = () async => [budiRow];
      await tester.pump(const Duration(seconds: 16));
      expect(users.session.status, SessionStatus.signedIn);
      final calls = db.calls.length;
      await tester.pump(const Duration(minutes: 1));
      expect(db.calls, hasLength(calls), reason: 'nothing left to retry');
      auth.dispose();
    });

    test('a number changed in the other app reaches this login', () async {
      final user = FakeFirebaseUser('budi', phoneNumber: '+62811')
        ..phoneElsewhere = '+62812';
      final session = settled();
      firebase.signInAs(user);
      expect((await session).account?.phone, '+62812');
      expect(user.refreshes, 1);
      await users.reload();
      expect(user.refreshes, 1, reason: 'only when it differs');
    });

    test('quick edits do not undo each other', () async {
      final session = settled();
      firebase.signInAs(FakeFirebaseUser('budi', phoneNumber: '+62812'));
      await session;
      await Future.wait([
        users.updateProfile((u) => u.copyWith(notifyOrders: false)),
        users.updateProfile((u) => u.copyWith(notifyPromo: false)),
        users.updateProfile((u) => u.copyWith(notifyPromo: true)),
        users.updateProfile((u) => u),
      ]);
      expect(db.edits, [
        {'notify_orders': false},
        {'notify_promo': false},
        {'notify_promo': true},
      ]);
      expect(users.signedUserOrNull!.notifyOrders, isFalse);
      expect(users.signedUserOrNull!.notifyPromo, isTrue);
    });

    test('a shop proof goes while the account still reaches it', () async {
      db.profile = () async => [
        {...budiRow, 'partner_id': 'warung'},
      ];
      final session = settled();
      firebase.signInAs(FakeFirebaseUser('budi', phoneNumber: '+62812'));
      await session;
      await users.deleteAccount();
      final gone = db.calls.indexOf('delete_my_account');
      expect(db.calls.indexOf('warung/proof.jpg'), inInclusiveRange(0, gone));
      expect(db.calls.indexOf('budi/proof.jpg'), greaterThan(gone));
    });

    test('a login that cannot be deleted is signed out', () async {
      final session = settled();
      final login = FakeFirebaseUser('budi', phoneNumber: '+62812')
        ..refusesDelete = true;
      firebase.signInAs(login);
      await session;
      await expectLater(
        users.deleteAccount(),
        throwsA(
          isA<AppException>().having(
            (e) => e.code,
            'code',
            'login_not_removed',
          ),
        ),
      );
      await pumpEventQueue();
      expect(users.session.status, SessionStatus.guest);
      expect(local.user, isNull);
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

  test('phone: an operator that Firebase does not send to', () async {
    final (controller, state, _) = signIn();
    await pumpEventQueue();
    firebase.smsRefusal = FirebaseAuthException(
      code: 'unknown',
      message: 'An internal error has occurred. [ Error code:39 ]',
    );
    await controller.sendCode('0895 1234 5678');
    expect(state().error, contains('operator lain'));
    expect(auth.codeWait, Duration.zero);
  });

  test('codes: one a minute, five in four hours, on this phone', () async {
    const wrong = '+628999999999';
    const right = '+628123456789';
    var time = DateTime(2026, 12, 31, 10);
    AuthRepo restarted() =>
        AuthRepo(firebase, db, local, logger: logger, now: () => time);
    var phone = restarted();
    firebase.phoneOwner = FakeFirebaseUser('budi', phoneNumber: right);
    final refused = throwsA(
      isA<AppException>().having((e) => e.code, 'code', 'code_wait'),
    );

    await expectLater(phone.sendCode(wrong), throwsA(isA<AppException>()));
    expect(phone.codeWait, Duration.zero, reason: 'nothing was sent');

    final both = [phone.sendCode(right), phone.sendCode(right)];
    await expectLater(both.last, refused);
    await both.first;
    expect(phone.codeWait, const Duration(minutes: 1));
    phone = restarted();
    await expectLater(phone.sendCode(wrong), refused, reason: 'any number');

    for (var i = 0; i < 4; i++) {
      time = time.add(const Duration(minutes: 1));
      await phone.sendCode(right);
    }
    time = time.add(const Duration(minutes: 1));
    await expectLater(phone.sendCode(right), refused);
    expect(phone.codeWait, const Duration(hours: 3, minutes: 55));
    time = time.add(phone.codeWait);
    await phone.sendCode(right);

    time = time.subtract(const Duration(days: 1));
    expect(phone.codeWait, Duration.zero, reason: 'the clock was set back');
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
    firebase.signInAs(FakeFirebaseUser('budi', email: 'budi@example.com'));
    await pumpEventQueue();
    expect(state().step, SignInStep.register);

    await controller.register('Budi');
    await pumpEventQueue();
    expect(state().step, SignInStep.done);
    expect(container.read(currentUserProvider)?.name, 'Budi');

    await controller.startOver();
    await pumpEventQueue();
    expect(state().step, SignInStep.contact);
    expect(container.read(currentUserProvider), isNull);
  });

  group('Google on a phone', () {
    late FakeGoogle google;

    setUp(() {
      google = FakeGoogle();
      users.dispose();
      auth.dispose();
      auth = AuthRepo(firebase, db, local, logger: logger, google: google);
      users = UserRepo(db, auth, local, FakeOnlineStorage(), logger: logger);
    });

    test('closed, then an account chosen', () async {
      final (controller, state, _) = signIn();
      await pumpEventQueue();
      await controller.signInWithGoogle();
      expect(state().error, contains('ditutup'));
      expect(state().busy, isFalse);

      firebase.googleOwners['token'] = FakeFirebaseUser(
        'budi',
        email: 'budi@gmail.com',
      );
      google.picks = 'token';
      await controller.signInWithGoogle();
      await pumpEventQueue();
      expect(state().step, SignInStep.done);
      expect(auth.account?.email, 'budi@gmail.com');
      expect(google.calls, [
        'initialize',
        'authenticate',
        'authenticate',
        'signOut',
      ]);
    });

    test('linked to a phone login', () async {
      final login = FakeFirebaseUser('budi', phoneNumber: '+62812');
      firebase.signInAs(login);
      google.picks = 'token';
      await expectLater(
        auth.linkGoogle(),
        throwsA(
          isA<AppException>().having(
            (e) => e.message,
            'message',
            contains('akun Mapalus lain'),
          ),
        ),
      );
      expect(auth.account?.email, isEmpty);

      login.googleEmail = 'budi@gmail.com';
      final before = login.refreshes;
      await auth.linkGoogle();
      expect(auth.account?.email, 'budi@gmail.com');
      expect(
        login.refreshes,
        before + 1,
        reason: 'the database reads the token',
      );
    });
  });

  test('Google in the console: window closed, then chosen', () async {
    final (controller, state, _) = signIn();
    await pumpEventQueue();
    await controller.signInWithGoogle();
    expect(state().error, contains('ditutup'));
    expect(state().busy, isFalse);

    firebase.googleOwner = FakeFirebaseUser(
      'ops',
      email: 'ops@example.com',
      emailVerified: true,
    );
    await controller.signInWithGoogle();
    await pumpEventQueue();
    expect(state().session.account?.uid, 'ops');
    expect(state().error, isEmpty);
    final google = firebase.popup! as GoogleAuthProvider;
    expect(google.parameters, {'prompt': 'select_account'});
  });

  test('times keep their moment', () {
    const time = TimestampToDateTimeConverter();
    final noon = DateTime(2026, 12, 24, 12);
    expect(time.toJson(noon), endsWith('Z'));
    expect(time.fromJson(time.toJson(noon)), noon);
  });
}
