import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_partner/app/modules/home/orders/orders_state.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'orders_controller.g.dart';

@riverpod
class OrdersNotifier extends _$OrdersNotifier {
  StreamSubscription<List<OrderApp>>? _ordersSub;

  @override
  OrdersState build() {
    final cachedPartner = ref.watch(localStorageServiceProvider).readPartner();
    final partnerId = cachedPartner?.id;
    if (partnerId == null) {
      debugPrint('[Orders] partnerId is null — partner not cached');
      return const OrdersState(isLoading: false);
    }

    debugPrint(
      '[Orders] subscribing to Firestore stream for partnerId=$partnerId',
    );

    ref.onDispose(() {
      debugPrint('[Orders] disposing stream subscription');
      _ordersSub?.cancel();
    });

    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final todayEnd = todayStart.add(const Duration(days: 1));

    _ordersSub = ref
        .read(orderRepoProvider)
        .readOrdersStream(
          GetOrdersRequest(
            partnerId: partnerId,
            dateRange: DateTimeRange(start: todayStart, end: todayEnd),
          ),
        )
        .listen(
          (orders) {
            debugPrint('[Orders] stream received ${orders.length} orders');

            orders.sort((a, b) {
              final aW = _statusWeight(a.status);
              final bW = _statusWeight(b.status);
              if (aW != bW) return aW.compareTo(bW);
              return b.createdAt.compareTo(a.createdAt);
            });

            final filtered = state.activeFilter == null
                ? orders
                : orders.where((o) => o.status == state.activeFilter).toList();

            state = state.copyWith(
              allOrders: orders,
              filteredOrders: filtered,
              isLoading: false,
            );
          },
          onError: (error, stackTrace) {
            debugPrint('[Orders] stream error: $error');
          },
        );

    return const OrdersState();
  }

  int _statusWeight(OrderStatus status) => switch (status) {
    OrderStatus.placed => 0,
    OrderStatus.accepted => 1,
    OrderStatus.claimed => 2,
    OrderStatus.inTransit => 3,
    OrderStatus.delivered => 4,
    OrderStatus.finished => 5,
    OrderStatus.rejected => 6,
    OrderStatus.canceled => 7,
  };

  void setFilter(OrderStatus? filter) {
    final filtered = filter == null
        ? state.allOrders
        : state.allOrders.where((o) => o.status == filter).toList();
    state = state.copyWith(activeFilter: filter, filteredOrders: filtered);
  }

  Future<void> acceptOrder(OrderApp order) async {
    debugPrint('[Orders] acceptOrder: ${order.id}');
    final updated = order.copyWith(
      status: OrderStatus.accepted,
      confirmedAt: DateTime.now(),
      lastUpdate: DateTime.now(),
    );
    await ref
        .read(orderRepoProvider)
        .updateOrder(UpdateOrderRequest(orderApp: updated));
    debugPrint('[Orders] acceptOrder done: ${order.id}');
  }

  Future<void> rejectOrder(OrderApp order, String reason) async {
    debugPrint('[Orders] rejectOrder: ${order.id} reason=$reason');
    final updated = order.copyWith(
      status: OrderStatus.rejected,
      cancelReason: reason,
      lastUpdate: DateTime.now(),
    );
    await ref
        .read(orderRepoProvider)
        .updateOrder(UpdateOrderRequest(orderApp: updated));
    debugPrint('[Orders] rejectOrder done: ${order.id}');
  }
}
