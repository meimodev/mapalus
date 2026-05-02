import 'dart:async';
import 'dart:developer' show log;

import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'main_home_controller.g.dart';

@riverpod
class MainHomeNotifier extends _$MainHomeNotifier {
  StreamSubscription<List<ProductOrder>?>? _notificationSub;

  @override
  Future<void> build() async {
    ref.onDispose(() {
      _notificationSub?.cancel();
    });

    final appRepo = ref.read(appRepoProvider);
    final latestVersion = await appRepo.checkIfLatestVersion(false);
    if (!latestVersion) {
      // Will redirect via go_router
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
      initializationSettings,
      onDidReceiveNotificationResponse: (response) async {
        log('[MAIN HOME] onDidReceiveNotificationResponse $response');
      },
    );

    await flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(androidChannel);

    final initialMessage = await FirebaseMessaging.instance.getInitialMessage();
    if (initialMessage != null) {
      log('[MAIN HOME] Initial Message is not null $initialMessage');
      await _handleMessage(
        message: initialMessage,
        flutterLocalNotificationsPlugin: flutterLocalNotificationsPlugin,
        androidChannel: androidChannel,
      );
    }

    FirebaseMessaging.onMessage.listen((event) {
      log('[MAIN HOME] onMessage data $event');
      _handleMessage(
        message: event,
        flutterLocalNotificationsPlugin: flutterLocalNotificationsPlugin,
        androidChannel: androidChannel,
      );
    });
    FirebaseMessaging.onMessageOpenedApp.listen((event) {
      log('[MAIN HOME] onMessageOpenedApp data $event');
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
          importance: Importance.max,
          priority: Priority.high,
        );
      }

      await flutterLocalNotificationsPlugin.show(
        notification.hashCode,
        notification.title,
        notification.body,
        NotificationDetails(android: androidNotificationDetails),
      );
    }
  }
}
