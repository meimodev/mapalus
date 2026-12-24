import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'notification_controller.g.dart';

@riverpod
Stream<int> unreadNotificationCount(Ref ref) {
  final userId = ref.watch(currentUserProvider.select((user) => user?.id));
  if (userId == null) return Stream.value(0);
  return ref.watch(notificationRepoProvider).streamUnreadCount(userId);
}

@riverpod
class NotificationsNotifier extends _$NotificationsNotifier {
  @override
  Stream<List<UserNotification>> build() {
    final userId = ref.watch(currentUserProvider.select((user) => user?.id));
    if (userId == null) return Stream.value(const []);
    return ref.watch(notificationRepoProvider).streamNotifications(userId);
  }

  Future<void> markAsRead(String notificationId) =>
      ref.read(notificationRepoProvider).markAsRead(notificationId);

  Future<void> markAllAsRead() async {
    final user = ref.read(currentUserProvider);
    if (user == null) return;
    await ref.read(notificationRepoProvider).markAllAsRead(user.id);
  }

  Future<void> deleteNotification(String notificationId) async {
    final repo = ref.read(notificationRepoProvider);
    final before = state.value ?? const [];
    // The swiped row must be gone from the list at once.
    state = AsyncData([
      for (final item in before)
        if (item.id != notificationId) item,
    ]);
    try {
      await repo.deleteNotification(notificationId);
    } catch (_) {
      if (ref.mounted) state = AsyncData(before);
      rethrow;
    }
  }
}
