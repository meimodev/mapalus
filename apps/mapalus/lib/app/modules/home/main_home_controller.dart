import 'dart:async';

import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'main_home_controller.g.dart';

@riverpod
class MainHomeNotifier extends _$MainHomeNotifier {
  StreamSubscription<List<ProductOrder>?>? _notificationSub;

  ScopedLogger get _log => ref.read(loggingServiceProvider).logger(LogCategory.messaging);

  @override
  Future<void> build() async {
    ref.onDispose(() {
      _notificationSub?.cancel();
    });

    final appRepo = ref.read(appRepoProvider);
    final latestVersion = await appRepo.checkIfLatestVersion(false);
    if (!latestVersion) {
      return;
    }

    _initNotificationHandler();
  }

  void _initNotificationHandler() async {
    const androidChannel = AndroidNotificationChannel(
      'order_channel',
      'order channel',
      description: 'used to handle order notification exclusively',
      importance: Importance.high,
      enableVibration: true,
      enableLights: true,
      playSound: true,
      showBadge: true,
    );

    final flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();

    const initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const initializationSettingsIos = DarwinInitializationSettings();

    const initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
      iOS: initializationSettingsIos,
    );

    await flutterLocalNotificationsPlugin.initialize(
      settings: initializationSettings,
      onDidReceiveNotificationResponse: (response) async {
        _log.info('onDidReceiveNotificationResponse', response.toString());
      },
    );

    await flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(androidChannel);

    final initialMessage = await FirebaseMessaging.instance.getInitialMessage();
    if (initialMessage != null) {
      _log.info('initialMessage', initialMessage.messageId);
      await _handleMessage(
        message: initialMessage,
        flutterLocalNotificationsPlugin: flutterLocalNotificationsPlugin,
        androidChannel: androidChannel,
      );
    }

    FirebaseMessaging.onMessage.listen((event) {
      _log.info('onMessage', event.messageId);
      _handleMessage(
        message: event,
        flutterLocalNotificationsPlugin: flutterLocalNotificationsPlugin,
        androidChannel: androidChannel,
      );
    });
    FirebaseMessaging.onMessageOpenedApp.listen((event) {
      _log.info('onMessageOpenedApp', event.messageId);
      _handleMessage(
        message: event,
        flutterLocalNotificationsPlugin: flutterLocalNotificationsPlugin,
        androidChannel: androidChannel,
      );
    });
  }

  Future<void> _handleMessage({
    required RemoteMessage message,
    required FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin,
    AndroidNotificationChannel? androidChannel,
  }) async {
    final notification = message.notification;
    if (notification != null) {
      final android = notification.android;
      AndroidNotificationDetails? androidNotificationDetails;
      if (android != null) {
        androidNotificationDetails = AndroidNotificationDetails(
          androidChannel!.id,
          androidChannel.name,
          channelDescription: androidChannel.description,
        );
      }

      await flutterLocalNotificationsPlugin.show(
        id: notification.hashCode,
        title: notification.title,
        body: notification.body,
        notificationDetails:
            NotificationDetails(android: androidNotificationDetails),
      );

      unawaited(_persistNotificationToFirestore(message));
    }
  }

  Future<void> _persistNotificationToFirestore(RemoteMessage message) async {
    try {
      final userRepo = ref.read(userRepoProvider);
      final notificationRepo = ref.read(notificationRepoProvider);

      final user = await userRepo.getSignedUser();
      if (user == null) return;

      final notification = message.notification;
      final data = message.data;

      NotificationType type = NotificationType.system;
      if (data['type'] == 'order_update') {
        type = NotificationType.orderUpdate;
      } else if (data['type'] == 'promo') {
        type = NotificationType.promo;
      }

      await notificationRepo.createNotification(
        userId: user.documentId,
        title: notification?.title ?? 'Notifikasi',
        body: notification?.body ?? '',
        type: type,
        payload: data,
      );
    } catch (e, st) {
      _log.error(
        'persistNotification',
        error: e,
        stackTrace: st,
      );
    }
  }
}
