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
    if (res == null) {
      _log.warning(
        'getDeliveryTimes',
        'config doc missing — falling back to default slots',
      );
      return DeliveryTimeConfig.fallback().toDeliveryTimes();
    }
    try {
      return DeliveryTimeConfig.fromJson(res).toDeliveryTimes();
    } catch (e, st) {
      _log.error(
        'getDeliveryTimes',
        detail: 'config doc unparseable — falling back to default slots',
        error: e,
        stackTrace: st,
      );
      return DeliveryTimeConfig.fallback().toDeliveryTimes();
    }
  }

  /// Admin: the *config-level* slot shape (per-slot `enabled`/discount/window),
  /// distinct from [getDeliveryTimes] which collapses config into runtime
  /// [DeliveryTime]s. The console edits this; falls back to defaults when the
  /// doc is missing or unparseable.
  Future<DeliveryTimeConfig> getDeliveryTimeConfig() async {
    final res = await firestoreService.getDeliveryTimes();
    if (res == null) return DeliveryTimeConfig.fallback();
    try {
      return DeliveryTimeConfig.fromJson(res);
    } catch (e, st) {
      _log.error(
        'getDeliveryTimeConfig',
        detail: 'config doc unparseable — falling back to defaults',
        error: e,
        stackTrace: st,
      );
      return DeliveryTimeConfig.fallback();
    }
  }

  /// Admin kill-switch: flip one slot's *Aktif* flag and persist. Reads the
  /// current config, applies the change, writes back (merge).
  Future<DeliveryTimeConfig> setSlotEnabled(
    DeliveryTimeName name,
    bool enabled,
  ) async {
    final next = (await getDeliveryTimeConfig()).withSlotEnabled(name, enabled);
    await firestoreService.setDeliveryTimes(next.toJson());
    _log.info('setSlotEnabled', '${name.name} -> $enabled');
    return next;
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
