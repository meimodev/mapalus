import 'dart:io';

import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

class AppRepo {
  final FirestoreService firestoreService;
  final NotificationService notificationService;
  final ScopedLogger _log;
  static const String adminPhone = '089503162551';

  AppRepo({
    required this.firestoreService,
    required this.notificationService,
    required ScopedLogger logger,
  }) : _log = logger;

  Future<List<DeliveryTime>> getDeliveryTimes() async {
    final res = await firestoreService.getDeliveryTimes();
    if (res == null) return [];
    final list = List<Map<String, dynamic>>.from(res['deliveries']);
    return list.map(DeliveryTime.fromJson).toList();
  }

  Future<bool> checkIfLatestVersion(bool isMapalus) async {
    final PackageInfo packageInfo = await PackageInfo.fromPlatform();

    final String version = packageInfo.version;
    final Version localVersion = Version.fromList(version.split('.'));

    final data = await firestoreService.getAppVersion(isMapalus: isMapalus);
    if (data == null) {
      _log.warning('checkIfLatestVersion', 'could not fetch remote version');
      return true; // assume latest if we can't check
    }
    final Version remoteVersion = Version.fromMap(data);

    _log.info(
      'checkIfLatestVersion',
      'local $localVersion remote $remoteVersion',
    );

    if (remoteVersion > localVersion) {
      return false;
    }
    return true;
  }

  Future<String> getCurrentVersion() async {
    final PackageInfo packageInfo = await PackageInfo.fromPlatform();
    return 'v${packageInfo.version}';
  }

  Future<DeliveryModifiers?> getDeliveryModifiers() async {
    final data = await firestoreService.getDeliveryModifiers();
    if (data == null) return null;
    return DeliveryModifiers.fromJson(data);
  }

  Future<Announcement?> getAppAnnouncement() async {
    final data = await firestoreService.getAppAnnouncement();
    return data != null ? Announcement.fromJson(data) : null;
  }

  Future<String> getUserDeviceInfo() async {
    if (Platform.isAndroid) return 'Android';
    if (Platform.isIOS) return 'iOS';
    return '';
  }

  Future<String> getPushNotificationToken() async {
    try {
      final fcmToken = await FirebaseMessaging.instance.getToken();
      return fcmToken ?? '';
    } catch (e, st) {
      _log.error('getPushNotificationToken', error: e, stackTrace: st);
      return '';
    }
  }

  Future<String?> sendNotification(PostNotificationRequest req) async {
    return await notificationService.postNotification(req);
  }
}
