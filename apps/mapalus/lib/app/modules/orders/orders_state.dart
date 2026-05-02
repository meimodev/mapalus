import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:mapalus_flutter_commons/models/models.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';

part 'orders_state.freezed.dart';

@freezed
abstract class OrdersState with _$OrdersState {
  const factory OrdersState({
    @Default([]) List<OrderApp> orders,
    @Default([]) List<OrderApp> tempOrders,
    @Default(false) bool isLoading,
    OrderStatus? activeFilter,
  }) = _OrdersState;
}
