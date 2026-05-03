import 'dart:developer' as dev;

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:mapalus_flutter_commons/providers.dart';
import 'package:mapalus_partner/app/modules/home/home_state.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'home_controller.g.dart';

@riverpod
class HomeController extends _$HomeController {
  final PageController pageViewController = PageController(initialPage: 0);

  @override
  Future<HomeState> build() async {
    final appRepo = ref.read(appRepoProvider);
    final userRepo = ref.read(userRepoProvider);
    final partnerRepo = ref.read(partnerRepoProvider);

    final latestVersion = await appRepo.checkIfLatestVersion(false);
    if (!latestVersion) {
      return const HomeState(loading: true);
    }

    final signedUser = await userRepo.getSignedUser();
    if (signedUser == null) {
      return const HomeState(loading: true);
    }

    final partner = await partnerRepo.setCurrentPartner(signedUser.partnerId!);

    _initNotificationHandler();
    await partnerRepo.updatePartnerMetaData(partner!);

    return const HomeState(loading: false, currentPageIndex: 0);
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

    final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
        FlutterLocalNotificationsPlugin();

    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    final initializationSettingsIos = const DarwinInitializationSettings();

    final InitializationSettings initializationSettings =
        InitializationSettings(
      android: initializationSettingsAndroid,
      iOS: initializationSettingsIos,
    );

    await flutterLocalNotificationsPlugin.initialize(
      settings: initializationSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) async {
        dev.log("notification payload ${response.payload}");
      },
    );

    FirebaseMessaging.onMessage.listen((event) {
      _handleMessage(
        message: event,
        flutterLocalNotificationsPlugin: flutterLocalNotificationsPlugin,
        androidChannel: androidChannel,
      );
    });
  }

  void _handleMessage({
    required RemoteMessage message,
    required FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin,
    AndroidNotificationChannel? androidChannel,
  }) {
    final RemoteNotification? notification = message.notification;

    if (notification != null) {
      final AndroidNotification? android = notification.android;
      if (android != null) {
        final AndroidNotificationDetails androidNotificationDetails =
            AndroidNotificationDetails(
          androidChannel!.id,
          androidChannel.name,
          channelDescription: androidChannel.description,
          importance: Importance.max,
          priority: Priority.high,
          ticker: 'ticker',
          enableVibration: true,
          enableLights: true,
        );

        final NotificationDetails notificationDetails =
            NotificationDetails(android: androidNotificationDetails);

        flutterLocalNotificationsPlugin.show(
          id: notification.hashCode,
          title: notification.title,
          body: notification.body,
          notificationDetails: notificationDetails,
        );
        return;
      }
    }
  }

  void onPressedNavigationButton(int value) {
    state = AsyncData(state.requireValue.copyWith(currentPageIndex: value));
    pageViewController.animateToPage(
      value,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOutCubic,
    );
  }

  void onPageViewChanged(int value) {}
}
