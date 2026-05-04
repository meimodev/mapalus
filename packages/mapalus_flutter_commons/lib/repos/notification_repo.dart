import 'dart:async';

import 'package:mapalus_flutter_commons/models/models.dart';
import 'package:mapalus_flutter_commons/services/services.dart';

class NotificationRepo {
  final FirestoreService _api;
  final ScopedLogger _log;

  NotificationRepo({
    required FirestoreService api,
    required ScopedLogger logger,
  }) : _api = api,
       _log = logger;

  Stream<List<UserNotification>> streamNotifications(String userId) {
    return _api
        .streamUserNotifications(userId)
        .map((list) => list.map(_fromMap).toList());
  }

  Stream<int> streamUnreadCount(String userId) {
    return _api.streamUnreadNotificationCount(userId);
  }

  Future<String> createNotification({
    required String userId,
    required String title,
    required String body,
    NotificationType type = NotificationType.system,
    Map<String, dynamic> payload = const {},
  }) async {
    _log.info('createNotification', title);
    try {
      return _api.createNotification(
        userId: userId,
        data: {
          'title': title,
          'body': body,
          'timestamp': DateTime.now().toIso8601String(),
          'type': _notificationTypeValue(type),
          'payload': payload,
          'is_read': false,
        },
      );
    } catch (e, st) {
      _log.error('createNotification', detail: title, error: e, stackTrace: st);
      rethrow;
    }
  }

  String _notificationTypeValue(NotificationType type) {
    switch (type) {
      case NotificationType.orderUpdate:
        return 'order_update';
      case NotificationType.promo:
        return 'promo';
      case NotificationType.system:
        return 'system';
    }
  }

  Future<void> markAsRead(String notificationId) async {
    _log.info('markAsRead', notificationId);
    try {
      return _api.markNotificationAsRead(notificationId: notificationId);
    } catch (e, st) {
      _log.error(
        'markAsRead',
        detail: notificationId,
        error: e,
        stackTrace: st,
      );
      rethrow;
    }
  }

  Future<void> markAllAsRead(String userId) async {
    _log.info('markAllAsRead', userId);
    try {
      return _api.markAllNotificationsAsRead(userId);
    } catch (e, st) {
      _log.error('markAllAsRead', detail: userId, error: e, stackTrace: st);
      rethrow;
    }
  }

  Future<void> deleteNotification(String notificationId) async {
    _log.info('deleteNotification', notificationId);
    try {
      return _api.deleteNotification(notificationId);
    } catch (e, st) {
      _log.error(
        'deleteNotification',
        detail: notificationId,
        error: e,
        stackTrace: st,
      );
      rethrow;
    }
  }

  UserNotification _fromMap(Map<String, dynamic> map) {
    return UserNotification.fromJson(map.cast<String, Object?>());
  }
}
