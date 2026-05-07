import 'dart:async';

import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'notification_controller.g.dart';

@riverpod
Stream<int> unreadNotificationCount(Ref ref) async* {
  final userRepo = ref.watch(userRepoProvider);
  final notificationRepo = ref.watch(notificationRepoProvider);

  final user = await userRepo.getSignedUser();
  if (user == null) {
    yield 0;
    return;
  }

  yield* notificationRepo.streamUnreadCount(user.documentId);
}

@riverpod
class NotificationsNotifier extends _$NotificationsNotifier {
  StreamSubscription<List<UserNotification>>? _subscription;

  @override
  Future<List<UserNotification>> build() async {
    final user = await ref.read(userRepoProvider).getSignedUser();
    if (user == null) {
      return [];
    }

    final notificationRepo = ref.read(notificationRepoProvider);
    ref.onDispose(() {
      _subscription?.cancel();
    });

    final completer = Completer<List<UserNotification>>();
    _subscription = notificationRepo
        .streamNotifications(user.documentId)
        .listen((notifications) {
          if (!completer.isCompleted) {
            completer.complete(notifications);
          } else {
            state = AsyncData(notifications);
          }
        });

    return completer.future;
  }

  Future<void> markAsRead(String notificationId) async {
    await ref.read(notificationRepoProvider).markAsRead(notificationId);
  }

  Future<void> markAllAsRead() async {
    final user = await ref.read(userRepoProvider).getSignedUser();
    if (user == null) return;
    await ref.read(notificationRepoProvider).markAllAsRead(user.documentId);
  }

  Future<void> deleteNotification(String notificationId) async {
    await ref.read(notificationRepoProvider).deleteNotification(notificationId);
  }
}
