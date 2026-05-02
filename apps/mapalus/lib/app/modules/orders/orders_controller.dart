import 'package:mapalus/app/modules/orders/orders_state.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'orders_controller.g.dart';

@riverpod
class OrdersNotifier extends _$OrdersNotifier {
  @override
  OrdersState build() {
    _populateOrders();
    return const OrdersState();
  }

  void _populateOrders() async {
    state = state.copyWith(isLoading: true);
    state = state.copyWith(isLoading: false);
  }

  void onChangeFilterActiveIndex(OrderStatus? status) {
    if (status == null) {
      state = state.copyWith(
        orders: state.tempOrders,
        activeFilter: null,
      );
      return;
    }
    if (state.tempOrders.length != state.orders.length) {
      state = state.copyWith(orders: state.tempOrders);
    }
    state = state.copyWith(
      orders: state.orders
          .where((element) => element.status == status)
          .toList(),
      activeFilter: status,
    );
  }
}
