import 'dart:async';

import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'order_detail_controller.g.dart';

@riverpod
class OrderDetailNotifier extends _$OrderDetailNotifier {
  StreamSubscription<OrderApp>? _orderSub;

  @override
  Future<OrderApp> build(String orderId) async {
    ref.onDispose(() {
      _orderSub?.cancel();
    });

    final completer = Completer<OrderApp>();

    _orderSub = ref
        .read(orderRepoProvider)
        .readOrderDetailStream(orderId)
        .listen((order) {
          if (!completer.isCompleted) {
            completer.complete(order);
          } else {
            state = AsyncData(order);
          }
        });

    return completer.future;
  }

  /// Accept the order, choosing how it will be delivered. `selfDeliver` keeps
  /// the legacy merchant-carried path; `needsDriver` puts it in the kurir pool.
  /// See CONTEXT.md "Fulfillment type".
  Future<void> acceptOrder({
    FulfillmentType fulfillment = FulfillmentType.selfDeliver,
  }) async {
    final order = state.value;
    if (order == null) return;

    final updated = order.copyWith(
      status: OrderStatus.accepted,
      fulfillment: fulfillment,
      confirmedAt: DateTime.now(),
      lastUpdate: DateTime.now(),
    );
    await ref
        .read(orderRepoProvider)
        .updateOrder(UpdateOrderRequest(orderApp: updated));
  }

  Future<void> rejectOrder(String reason) async {
    final order = state.value;
    if (order == null) return;

    final updated = order.copyWith(
      status: OrderStatus.rejected,
      cancelReason: reason,
      lastUpdate: DateTime.now(),
    );
    await ref
        .read(orderRepoProvider)
        .updateOrder(UpdateOrderRequest(orderApp: updated));
  }

  Future<void> markDelivered() async {
    final order = state.value;
    if (order == null) return;

    final updated = order.copyWith(
      status: OrderStatus.delivered,
      deliveredAt: DateTime.now(),
      lastUpdate: DateTime.now(),
    );
    await ref
        .read(orderRepoProvider)
        .updateOrder(UpdateOrderRequest(orderApp: updated));
  }
}
