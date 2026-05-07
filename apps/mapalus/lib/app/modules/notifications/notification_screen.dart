import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

import 'notification_controller.dart';

class NotificationScreen extends ConsumerWidget {
  const NotificationScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncState = ref.watch(notificationsProvider);
    final notifications = asyncState.value ?? [];

    return Scaffold(
      backgroundColor: BaseColor.background,
      appBar: AppBar(
        backgroundColor: BaseColor.background,
        title: Text('Notifikasi', style: BaseTypography.heading),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          color: BaseColor.foreground,
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          if (notifications.any((n) => !n.isRead))
            TextButton(
              onPressed: () {
                ref.read(notificationsProvider.notifier).markAllAsRead();
              },
              child: Text(
                'Tandai semua dibaca',
                style: BaseTypography.small.toAccent.w600,
              ),
            ),
        ],
      ),
      body: asyncState.isLoading
          ? const Center(
              child: CircularProgressIndicator(color: BaseColor.accent),
            )
          : notifications.isEmpty
          ? _EmptyState()
          : _NotificationList(notifications: notifications),
    );
  }
}

class _EmptyState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.notifications_none_rounded,
            size: 64,
            color: BaseColor.muted,
          ),
          Gap.h16,
          Text(
            'Belum ada notifikasi',
            style: BaseTypography.bodyMedium.copyWith(color: BaseColor.muted),
          ),
          Gap.h8,
          Text(
            'Notifikasi pesanan dan promo akan muncul di sini',
            style: BaseTypography.small.copyWith(color: BaseColor.muted),
          ),
        ],
      ),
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
      padding: const EdgeInsets.symmetric(horizontal: 16),
      children: [
        for (final entry in grouped.entries) ...[
          Gap.h8,
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(entry.key, style: BaseTypography.label),
          ),
          for (final notification in entry.value)
            _NotificationItem(notification: notification),
        ],
        Gap.h24,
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

  IconData _iconForType(NotificationType type) {
    switch (type) {
      case NotificationType.orderUpdate:
        return Icons.local_shipping_rounded;
      case NotificationType.promo:
        return Icons.sell_rounded;
      case NotificationType.system:
        return Icons.info_outline_rounded;
    }
  }

  Color _colorForType(NotificationType type) {
    switch (type) {
      case NotificationType.orderUpdate:
        return BaseColor.accent;
      case NotificationType.promo:
        return BaseColor.success;
      case NotificationType.system:
        return BaseColor.muted;
    }
  }

  String _timeAgo(DateTime timestamp) {
    final now = DateTime.now();
    final diff = now.difference(timestamp);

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
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: BaseColor.danger.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(BaseSize.radiusMd),
        ),
        child: const Icon(
          Icons.delete_outline_rounded,
          color: BaseColor.danger,
        ),
      ),
      onDismissed: (_) {
        ref
            .read(notificationsProvider.notifier)
            .deleteNotification(notification.id);
      },
      child: GestureDetector(
        onTap: () {
          if (!notification.isRead) {
            ref
                .read(notificationsProvider.notifier)
                .markAsRead(notification.id);
          }
        },
        child: Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: notification.isRead
                ? BaseColor.background
                : BaseColor.surface,
            border: Border.all(color: BaseColor.border),
            borderRadius: BorderRadius.circular(BaseSize.radiusMd),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: typeColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  _iconForType(notification.type),
                  size: 18,
                  color: typeColor,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            notification.title,
                            style: notification.isRead
                                ? BaseTypography.bodyMedium.copyWith(
                                    color: BaseColor.foreground,
                                  )
                                : BaseTypography.bodyMedium.bold,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _timeAgo(notification.timestamp),
                          style: BaseTypography.small.toMuted,
                        ),
                      ],
                    ),
                    Gap.h4,
                    Text(
                      notification.body,
                      style: BaseTypography.small.toMuted,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (!notification.isRead)
                Padding(
                  padding: const EdgeInsets.only(left: 8, top: 14),
                  child: Container(
                    width: 7,
                    height: 7,
                    decoration: const BoxDecoration(
                      color: BaseColor.accent,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
