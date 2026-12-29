import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus/app/modules/orders/orders_state.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'orders_controller.g.dart';

@riverpod
class OrdersNotifier extends _$OrdersNotifier {
  StreamSubscription<List<OrderApp>>? _sub;

  @override
  OrdersState build() {
    // Only a different person restarts this, not an edited profile.
    ref.watch(currentUserProvider.select((user) => user?.id));
    final user = ref.read(currentUserProvider);
    if (user == null) return const OrdersState();

    ref.onDispose(() {
      _sub?.cancel();
    });

    // Not watched: a longer list must not start over from loading.
    ref.listen(
      listWindowProvider(orderHistoryList),
      (_, window) => _load(user.id, window.rows),
      fireImmediately: true,
    );

    return const OrdersState(isLoading: true);
  }

  void _load(String userId, int rows) {
    _sub?.cancel();
    _sub = ref
        .read(orderRepoProvider)
        .readCustomerOrdersStream(userId, past: rows + 1)
        .listen(
          (orders) {
            final past = orders.where((o) => !o.status.isActive).length;
            state = OrdersState(orders: orders, more: past > rows);
          },
          onError: (Object error, StackTrace _) {
            state = state.copyWith(
              isLoading: false,
              error: AppException.messageOf(error),
            );
          },
        );
  }
}

const orderHistoryList = 'order-history';
