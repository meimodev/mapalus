import 'package:mapalus_flutter_commons/models/models.dart';
import 'package:mapalus_flutter_commons/services/services.dart';

/// Notifications for the consumer app. The database writes them; the app only reads, marks and deletes.
class NotificationRepo {
  NotificationRepo(this._db);

  final SupabaseService _db;

  static const _app = 'consumer';

  /// The newest [limit].
  Stream<List<UserNotification>> streamNotifications(
    String userId, {
    required int limit,
  }) => _db.watch('notifications', () async {
    final rows = await _db.select(
      'notifications',
      equals: {'user_id': userId, 'app': _app},
      limit: limit,
    );
    return rows.map(UserNotification.fromJson).toList();
  }, where: ('user_id', userId));

  Stream<bool> streamHasUnread(String userId) =>
      _db.watch('notifications', () async {
        final unread = await _db.select(
          'notifications',
          equals: {'user_id': userId, 'app': _app, 'is_read': false},
          limit: 1,
        );
        return unread.isNotEmpty;
      }, where: ('user_id', userId));

  Future<void> markAsRead(String notificationId) =>
      _db.update('notifications', notificationId, {'is_read': true});

  Future<void> markAllAsRead(String userId) => _db.updateWhere(
    'notifications',
    {'user_id': userId, 'app': _app, 'is_read': false},
    {'is_read': true},
  );

  Future<void> deleteNotification(String notificationId) =>
      _db.delete('notifications', notificationId);
}
