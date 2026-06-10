import 'dart:async';

import 'package:mapalus/app/modules/orders/orders_state.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'orders_controller.g.dart';

@riverpod
class OrdersNotifier extends _$OrdersNotifier {
  StreamSubscription<List<OrderApp>>? _sub;

  @override
  OrdersState build() {
    final user = ref.watch(localStorageServiceProvider).readUser();
    if (user == null || user.documentId.isEmpty) {
      return const OrdersState(isLoading: false);
    }

    ref.onDispose(() {
      _sub?.cancel();
    });

    _sub = ref
        .read(orderRepoProvider)
        .readOrdersStream(GetOrdersRequest(userApp: user))
        .listen(
          (orders) {
            orders.sort((a, b) => b.createdAt.compareTo(a.createdAt));
            state = state.copyWith(orders: orders, isLoading: false);
          },
          onError: (Object error, StackTrace _) {
            state = state.copyWith(isLoading: false);
          },
        );

    return const OrdersState(isLoading: true);
  }
}
