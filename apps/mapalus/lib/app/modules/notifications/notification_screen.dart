import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

import 'notification_controller.dart';

/// Notifikasi — DS-widget rebuild (Iter 8). Grouped list on MCard, MAppBar,
/// MEmptyState. Behaviour (group-by-date, swipe-to-delete, mark-read) kept.
class NotificationScreen extends ConsumerWidget {
  const NotificationScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncState = ref.watch(notificationsProvider);
    final notifications = asyncState.value ?? [];
    final hasUnread = notifications.any((n) => !n.isRead);

    return Scaffold(
      backgroundColor: BaseColor.canvas,
      appBar: MAppBar(
        title: 'Notifikasi',
        center: true,
        actions: [
          if (hasUnread)
            TextButton(
              onPressed: () => tryOrTell(
                context,
                ref.read(notificationsProvider.notifier).markAllAsRead,
              ),
              child: Text(
                'Tandai semua',
                style: BaseTypography.caption.copyWith(
                  color: BaseColor.brand,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
      body: asyncState.isLoading && !asyncState.hasValue
          ? const Center(
              child: CircularProgressIndicator(color: BaseColor.brand),
            )
          : asyncState.hasError && notifications.isEmpty
          ? Center(
              child: MEmptyState(
                icon: Icons.error_outline_rounded,
                title: 'Gagal memuat',
                subtitle: AppException.messageOf(asyncState.error!),
                actionLabel: 'Coba lagi',
                onAction: () => ref.invalidate(notificationsProvider),
              ),
            )
          : notifications.isEmpty
          ? const Center(
              child: MEmptyState(
                icon: Icons.notifications_none_rounded,
                title: 'Belum ada notifikasi',
                subtitle: 'Notifikasi pesanan dan promo akan muncul di sini.',
              ),
            )
          : _NotificationList(notifications: notifications),
    );
  }
}

class _NotificationList extends StatelessWidget {
  const _NotificationList({required this.notifications});

  final List<UserNotification> notifications;

  @override
  Widget build(BuildContext context) {
    final grouped = _groupByDate(notifications);

    return ListView(
      padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 24.h),
      children: [
        for (final entry in grouped.entries) ...[
          Padding(
            padding: EdgeInsets.fromLTRB(4.w, 12.h, 4.w, 8.h),
            child: Text(entry.key, style: BaseTypography.overline),
          ),
          for (final notification in entry.value)
            Padding(
              padding: EdgeInsets.only(bottom: 8.h),
              child: _NotificationItem(notification: notification),
            ),
        ],
      ],
    );
  }

  Map<String, List<UserNotification>> _groupByDate(
    List<UserNotification> notifications,
  ) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));

    final grouped = <String, List<UserNotification>>{
      'Hari Ini': [],
      'Kemarin': [],
      'Lebih Lama': [],
    };

    for (final n in notifications) {
      final date = DateTime(
        n.timestamp.year,
        n.timestamp.month,
        n.timestamp.day,
      );
      if (date == today) {
        grouped['Hari Ini']!.add(n);
      } else if (date == yesterday) {
        grouped['Kemarin']!.add(n);
      } else {
        grouped['Lebih Lama']!.add(n);
      }
    }

    grouped.removeWhere((_, v) => v.isEmpty);
    return grouped;
  }
}

class _NotificationItem extends ConsumerWidget {
  const _NotificationItem({required this.notification});

  final UserNotification notification;

  IconData _iconForType(NotificationType type) => switch (type) {
    NotificationType.orderUpdate => Icons.local_shipping_rounded,
    NotificationType.promo => Icons.sell_rounded,
    NotificationType.system => Icons.info_outline_rounded,
  };

  Color _colorForType(NotificationType type) => switch (type) {
    NotificationType.orderUpdate => BaseColor.brand,
    NotificationType.promo => BaseColor.success,
    NotificationType.system => BaseColor.inkLo,
  };

  String _timeAgo(DateTime timestamp) {
    final diff = DateTime.now().difference(timestamp);
    if (diff.inMinutes < 1) return 'Baru saja';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m';
    if (diff.inHours < 24) return '${diff.inHours}j';
    return '${diff.inDays}h';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final typeColor = _colorForType(notification.type);

    return Dismissible(
      key: Key(notification.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: EdgeInsets.only(right: 20.w),
        decoration: BoxDecoration(
          color: BaseColor.dangerSoft,
          borderRadius: BorderRadius.circular(16.r),
        ),
        child: const Icon(
          Icons.delete_outline_rounded,
          color: BaseColor.danger,
        ),
      ),
      onDismissed: (_) {
        final notifier = ref.read(notificationsProvider.notifier);
        tryOrTell(context, () => notifier.deleteNotification(notification.id));
      },
      child: MCard(
        background: notification.isRead
            ? BaseColor.surface
            : BaseColor.surfaceAlt,
        onTap: notification.isRead
            ? null
            : () => tryOrTell(
                context,
                () => ref
                    .read(notificationsProvider.notifier)
                    .markAsRead(notification.id),
              ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 36.w,
              height: 36.w,
              decoration: BoxDecoration(
                color: typeColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10.r),
              ),
              child: Icon(
                _iconForType(notification.type),
                size: 18.sp,
                color: typeColor,
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          notification.title,
                          style: notification.isRead
                              ? BaseTypography.body.copyWith(
                                  color: BaseColor.inkHi,
                                )
                              : BaseTypography.bodyStrong.copyWith(
                                  color: BaseColor.inkHi,
                                ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      SizedBox(width: 8.w),
                      Text(
                        _timeAgo(notification.timestamp),
                        style: BaseTypography.caption.copyWith(
                          color: BaseColor.inkLo,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    notification.body,
                    style: BaseTypography.caption.copyWith(
                      color: BaseColor.inkLo,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            if (!notification.isRead)
              Padding(
                padding: EdgeInsets.only(left: 8.w, top: 6.h),
                child: Container(
                  width: 7.w,
                  height: 7.w,
                  decoration: const BoxDecoration(
                    color: BaseColor.brand,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
