import 'dart:async';
import 'dart:convert';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:mapalus_flutter_commons/repos/user_repo.dart';
import 'package:mapalus_flutter_commons/services/logging_service.dart';
import 'package:mapalus_flutter_commons/services/supabase_service.dart';

/// The `type` of a push that rings: an order that needs a kurir now. ADR-0021.
const orderAlarmType = 'order_alarm';

/// The same for a new order at an open shop.
const shopAlarmType = 'shop_alarm';

bool isAlarm(Map<String, dynamic> data) =>
    data['type'] == orderAlarmType || data['type'] == shopAlarmType;

/// The database says how long. The `push` function lets the message expire after the same time.
Duration alarmDuration(Map<String, dynamic> data) =>
    Duration(seconds: int.tryParse('${data['seconds']}') ?? 45);

const _alarmId = 1;

/// Rings until it is answered or [alarmDuration] is over, on the alarm volume. Android opens the
/// app over the lock screen; on a phone in use it shows a banner instead. Android only.
Future<void> ringForOrder(Map<String, dynamic> data) async {
  if (defaultTargetPlatform != TargetPlatform.android) return;
  await FlutterLocalNotificationsPlugin().show(
    id: _alarmId,
    title: data['title'] as String?,
    body: data['body'] as String?,
    payload: jsonEncode(data),
    notificationDetails: NotificationDetails(
      android: AndroidNotificationDetails(
        // Android keeps a channel's sound as first created: a change needs a new id.
        'order_alarm',
        'Alarm pesanan',
        channelDescription: 'Berdering untuk pesanan yang menunggu jawabanmu',
        icon: 'ic_notification',
        importance: Importance.max,
        priority: Priority.max,
        category: AndroidNotificationCategory.alarm,
        visibility: NotificationVisibility.public,
        audioAttributesUsage: AudioAttributesUsage.alarm,
        // In the partner app, `res/raw/order_alarm.m4a`.
        sound: const RawResourceAndroidNotificationSound('order_alarm'),
        vibrationPattern: Int64List.fromList([0, 800, 400, 800, 400]),
        additionalFlags: Int32List.fromList([4]), // FLAG_INSISTENT: repeats
        timeoutAfter: alarmDuration(data).inMilliseconds,
        fullScreenIntent: true,
        ongoing: true,
      ),
    ),
  );
}

/// Runs by itself, without the app, when a push arrives and the app is not on screen.
@pragma('vm:entry-point')
Future<void> ringInBackground(RemoteMessage message) async {
  if (isAlarm(message.data)) await ringForOrder(message.data);
}

/// Push notifications on this phone. The database decides who is told what; see the `push` function.
class PushService {
  PushService(
    this._messaging,
    this._users,
    this._db, {
    required ScopedLogger logger,
  }) : _log = logger;

  final FirebaseMessaging _messaging;
  final UserRepo _users;
  final SupabaseService _db;
  final ScopedLogger _log;

  final _subs = <StreamSubscription<Object?>>[];

  /// Whose notifications this phone gets now.
  String? _owner;

  Timer? _retry;

  /// One at a time: dropping the old address must not catch the next person's new one.
  Future<void> _work = Future.value();

  void dispose() {
    _owner = null;
    _retry?.cancel();
    for (final sub in _subs) {
      sub.cancel();
    }
  }

  /// Points this phone's notifications at whoever is signed in. [app] is `consumer` or `partner`.
  void followLogin(String app) {
    void register() {
      _retry?.cancel();
      _then(() async {
        final owner = _owner;
        try {
          await _register(app);
        } catch (_) {
          // Without this the phone stays silent until the app restarts.
          if (owner != null && owner == _owner) {
            _retry = Timer(const Duration(minutes: 1), register);
          }
          rethrow;
        }
      });
    }

    void follow(Session session) {
      final user = session.user?.id;
      if (session.status == SessionStatus.signedIn && user != _owner) {
        _owner = user;
        register();
      } else if (session.status == SessionStatus.guest) {
        _retry?.cancel();
        _owner = null;
        // Needs no login, and runs at every start as a guest, so signing out offline heals itself.
        // The database forgets the address the next time it fails.
        _then(_messaging.deleteToken);
      }
    }

    _subs
      ..add(_users.sessionStream.listen(follow))
      ..add(
        _messaging.onTokenRefresh.listen((_) {
          if (_owner != null) register();
        }),
      );
    follow(_users.session);
  }

  Future<void> _register(String app) async {
    if (_owner == null) return; // signed out while waiting
    final token = await _messaging.getToken();
    if (token == null || _owner == null) return;
    await _db.rpc('register_device', {
      'p_token': token,
      'p_app': app,
      'p_rings': app == 'partner',
    });
    _then(_messaging.requestPermission);
  }

  void _then(Future<void> Function() step) {
    _work = _work.then((_) => step()).catchError((Object e, StackTrace st) {
      _log.error('push address', error: e, stackTrace: st);
    });
  }

  /// Asks what the alarm needs. False if this phone may not show notifications at all.
  Future<bool> allowAlarm() async {
    final android = FlutterLocalNotificationsPlugin()
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android == null) return true;
    if (!(await android.requestNotificationsPermission() ?? true)) return false;
    // Android 14 and newer opens its settings for this. Without it there is only the ringing banner.
    await android.requestFullScreenIntentPermission();
    return true;
  }

  Future<void> stopAlarm() =>
      FlutterLocalNotificationsPlugin().cancel(id: _alarmId);

  /// Shows notifications while the app is open, and calls [onOpen] with the data of a tapped one,
  /// also when that tap started the app. An alarm calls it without a tap.
  Future<void> listen(void Function(Map<String, dynamic> data) onOpen) async {
    FirebaseMessaging.onBackgroundMessage(ringInBackground);
    await _messaging.setForegroundNotificationPresentationOptions(
      alert: true,
      sound: true,
    ); // iOS only
    _subs.add(
      FirebaseMessaging.onMessageOpenedApp.listen((m) => onOpen(m.data)),
    );
    final initial = await _messaging.getInitialMessage();
    if (initial != null) onOpen(initial.data);
    await listenLocal(onOpen);
  }

  /// The part of [listen] that needs no Firebase.
  @protected
  Future<void> listenLocal(
    void Function(Map<String, dynamic> data) onOpen,
  ) async {
    // `push` sends to this channel. Without it, Android uses a silent fallback.
    const channel = AndroidNotificationChannel(
      'order_channel',
      'Pesanan',
      description: 'Kabar tentang pesanan',
      importance: Importance.high,
    );
    final local = FlutterLocalNotificationsPlugin();
    void openLocal(NotificationResponse? response) {
      final payload = response?.payload;
      if (payload != null) onOpen(jsonDecode(payload) as Map<String, dynamic>);
    }

    await local.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_notification'),
        // The app asks for permission itself, after signing in.
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: openLocal,
    );
    await local
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(channel);

    _subs.add(
      FirebaseMessaging.onMessage.listen((message) {
        if (isAlarm(message.data)) {
          ringForOrder(message.data);
          onOpen(message.data);
          return;
        }
        final notification = message.notification;
        final android = notification?.android;
        if (notification == null || android == null) return;
        local.show(
          id: 0, // with the tag, the same key Firebase uses, so they replace each other
          title: notification.title,
          body: notification.body,
          payload: jsonEncode(message.data),
          notificationDetails: NotificationDetails(
            android: AndroidNotificationDetails(
              channel.id,
              channel.name,
              channelDescription: channel.description,
              importance: Importance.high,
              priority: Priority.high,
              tag: android.tag,
            ),
          ),
        );
      }),
    );

    final launch = await local.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp ?? false) {
      openLocal(launch!.notificationResponse);
    }
  }
}
