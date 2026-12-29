import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'notification_controller.g.dart';

@riverpod
Stream<bool> hasUnreadNotification(Ref ref) {
  final userId = ref.watch(currentUserProvider.select((user) => user?.id));
  if (userId == null) return Stream.value(false);
  return ref.watch(notificationRepoProvider).streamHasUnread(userId);
}

const notificationList = 'notifications';

@riverpod
class NotificationsNotifier extends _$NotificationsNotifier {
  @override
  Stream<ListPage<UserNotification>> build() {
    final userId = ref.watch(currentUserProvider.select((user) => user?.id));
    final window = ref.watch(listWindowProvider(notificationList));
    if (userId == null) return Stream.value(pageOf(const [], window));
    return ref
        .watch(notificationRepoProvider)
        .streamNotifications(userId, limit: window.rows + 1)
        .map((loaded) => pageOf(loaded, window));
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
    final before = state.requireValue;
    // The swiped row must be gone from the list at once.
    state = AsyncData((
      rows: [
        for (final item in before.rows)
          if (item.id != notificationId) item,
      ],
      more: before.more,
    ));
    try {
      await repo.deleteNotification(notificationId);
    } catch (_) {
      if (ref.mounted) state = AsyncData(before);
      rethrow;
    }
  }
}
