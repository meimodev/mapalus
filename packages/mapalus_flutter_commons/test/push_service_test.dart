import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapalus_flutter_commons/models/models.dart';
import 'package:mapalus_flutter_commons/repos/repos.dart';
import 'package:mapalus_flutter_commons/services/services.dart';

void main() {
  late FakeMessaging messaging;
  late FakeUsers users;
  late List<String> log;

  /// A widget test calls it again, so that its fake clock also runs the service's timers.
  void start() {
    log = [];
    messaging = FakeMessaging(log);
    users = FakeUsers();
    final service = PushService(
      messaging,
      users,
      FakeDb(log),
      logger: LoggingService(
        minimumLevel: LogLevel.error,
      ).logger(LogCategory.messaging),
    )..followLogin('partner');
    addTearDown(service.dispose);
  }

  setUp(start);

  UserApp user(String id) =>
      UserApp.fromJson({'id': id, 'name': id, 'phone': '+62812'});
  Future<List<String>> after(Session session) async {
    users.emit(session);
    await pumpEventQueue();
    final seen = [...log];
    log.clear();
    return seen;
  }

  test('only a finished sign-in registers, and only once', () async {
    expect(await after(const Session(SessionStatus.verifyEmail)), isEmpty);
    expect(
      await after(Session(SessionStatus.loading, user: user('budi'))),
      isEmpty,
    );
    final signedIn = Session(SessionStatus.signedIn, user: user('budi'));
    expect(await after(signedIn), ['register token-0 partner', 'permission']);
    expect(await after(signedIn), isEmpty, reason: 'a profile edit');
  });

  test('signing out drops the address before the next person', () async {
    await after(Session(SessionStatus.signedIn, user: user('budi')));
    users.emit(const Session(SessionStatus.guest));
    expect(await after(Session(SessionStatus.signedIn, user: user('siti'))), [
      'drop token-0',
      'register token-1 partner',
      'permission',
    ]);
  });

  test('a new address is saved, but not for a guest', () async {
    messaging.refresh.add('x');
    await pumpEventQueue();
    expect(log, isEmpty);
    await after(Session(SessionStatus.signedIn, user: user('budi')));
    messaging.refresh.add('x');
    await pumpEventQueue();
    expect(log.first, 'register token-0 partner');
  });

  test('a failure does not block later steps', () async {
    messaging.offline = true;
    expect(await after(const Session(SessionStatus.guest)), isEmpty);
    messaging.offline = false;
    expect(
      await after(Session(SessionStatus.signedIn, user: user('budi'))),
      contains('register token-0 partner'),
    );
  });

  testWidgets('a failed registration is tried again, but not for a guest', (
    tester,
  ) async {
    start();
    messaging.noToken = true;
    users.emit(Session(SessionStatus.signedIn, user: user('budi')));
    await tester.pump();
    expect(log, isEmpty);
    messaging.noToken = false;
    await tester.pump(const Duration(seconds: 61));
    expect(log, ['register token-0 partner', 'permission']);

    log.clear();
    messaging.noToken = true;
    messaging.refresh.add('x');
    await tester.pump();
    users.emit(const Session(SessionStatus.guest));
    messaging.noToken = false;
    await tester.pump(const Duration(minutes: 5));
    expect(log, ['drop token-0']);
  });
}

class FakeMessaging extends Fake implements FirebaseMessaging {
  FakeMessaging(this.log);

  final List<String> log;
  final refresh = StreamController<String>.broadcast();
  var offline = false;
  var noToken = false;
  var _token = 0;

  @override
  Stream<String> get onTokenRefresh => refresh.stream;
  @override
  Future<String?> getToken({
    String? vapidKey,
    String? serviceWorkerScriptPath,
  }) async => noToken ? throw Exception('offline') : 'token-$_token';
  @override
  Future<void> deleteToken() async {
    if (offline) throw Exception('offline');
    await Future<void>.delayed(Duration.zero);
    log.add('drop token-${_token++}');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName != #requestPermission) {
      return super.noSuchMethod(invocation);
    }
    log.add('permission');
    return Future.value(FakeSettings());
  }
}

class FakeSettings extends Fake implements NotificationSettings {}

class FakeUsers extends Fake implements UserRepo {
  final _sessions = StreamController<Session>.broadcast(sync: true);

  @override
  Session session = const Session(SessionStatus.loading);
  @override
  Stream<Session> get sessionStream => _sessions.stream;

  void emit(Session next) => _sessions.add(session = next);
}

class FakeDb extends Fake implements SupabaseService {
  FakeDb(this.log);

  final List<String> log;

  @override
  Future<dynamic> rpc(
    String name, [
    DbRow params = const {},
    Map<String, Object> equals = const {},
  ]) async {
    // Not expect(): that is refused while a widget test's clock runs.
    assert(name == 'register_device');
    assert(params['p_rings'] == (params['p_app'] == 'partner'));
    log.add('register ${params['p_token']} ${params['p_app']}');
  }
}
