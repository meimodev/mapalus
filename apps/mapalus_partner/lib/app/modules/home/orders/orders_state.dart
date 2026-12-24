import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

part 'orders_state.freezed.dart';

@freezed
abstract class OrdersState with _$OrdersState {
  const factory OrdersState({
    @Default([]) List<OrderApp> allOrders,
    @Default(true) bool isLoading,

    /// Set while the queue could not be loaded; it keeps retrying by itself.
    String? error,
  }) = _OrdersState;
}
