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

    _sub = ref
        .read(orderRepoProvider)
        .readOrdersStream(GetOrdersRequest(userApp: user))
        .listen(
          (orders) {
            state = OrdersState(orders: orders);
          },
          onError: (Object error, StackTrace _) {
            state = state.copyWith(
              isLoading: false,
              error: AppException.messageOf(error),
            );
          },
        );

    return const OrdersState(isLoading: true);
  }
}
