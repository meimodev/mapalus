import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

part 'orders_state.freezed.dart';

@freezed
abstract class OrdersState with _$OrdersState {
  const factory OrdersState({
    @Default([]) List<OrderApp> allOrders,
    @Default([]) List<OrderApp> filteredOrders,
    @Default(true) bool isLoading,
    OrderStatus? activeFilter,
  }) = _OrdersState;
}
