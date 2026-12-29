import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:mapalus_flutter_commons/models/models.dart';

part 'orders_state.freezed.dart';

@freezed
abstract class OrdersState with _$OrdersState {
  const factory OrdersState({
    /// Every open one and the newest of those that ended, newest first.
    @Default([]) List<OrderApp> orders,

    /// Whether more of those that ended can be loaded.
    @Default(false) bool more,
    @Default(false) bool isLoading,
    String? error,
  }) = _OrdersState;
}
