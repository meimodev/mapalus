import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_partner/app/modules/home/orders/orders_state.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'orders_controller.g.dart';

/// The merchant's queue: today's orders, plus older ones that still need work.
@riverpod
class OrdersNotifier extends _$OrdersNotifier {
  @override
  OrdersState build() {
    final partnerId = ref.watch(
      currentUserProvider.select((user) => user?.partnerId),
    );
    if (partnerId == null) return const OrdersState(isLoading: false);

    final now = DateTime.now();
    final sub = ref
        .watch(orderRepoProvider)
        .readOrdersStream(
          GetOrdersRequest(
            partnerId: partnerId,
            // Open-ended, or an app left open overnight would miss tomorrow's orders.
            dateRange: DateTimeRange(
              start: now.subtract(const Duration(days: 30)),
              end: now.add(const Duration(days: 365)),
            ),
          ),
        )
        .listen(
          (orders) => state = OrdersState(
            allOrders: orders.where(isInQueue).toList(), // newest first
            isLoading: false,
          ),
          onError: (Object e) => state = state.copyWith(
            isLoading: false,
            error: AppException.messageOf(e),
          ),
        );
    ref.onDispose(sub.cancel);
    return const OrdersState();
  }
}

bool isInQueue(OrderApp order) =>
    isToday(order.createdAt) ||
    !const {
      OrderStatus.finished,
      OrderStatus.rejected,
      OrderStatus.canceled,
    }.contains(order.status);

bool isToday(DateTime time) =>
    DateUtils.isSameDay(time.toLocal(), DateTime.now());

/// "Baru": waits for the shop to accept or reject it.
bool isNew(OrderApp order) => order.status == OrderStatus.placed;

/// "Diproses": accepted, also once a kurir has it.
bool isInProgress(OrderStatus status) =>
    status == OrderStatus.accepted ||
    status == OrderStatus.claimed ||
    status == OrderStatus.inTransit;

String timeAgo(DateTime t) {
  final d = DateTime.now().difference(t);
  if (d.inMinutes < 1) return 'baru saja';
  if (d.inMinutes < 60) return '${d.inMinutes} mnt lalu';
  if (d.inHours < 24) return '${d.inHours} jam lalu';
  return '${d.inDays} hr lalu';
}
