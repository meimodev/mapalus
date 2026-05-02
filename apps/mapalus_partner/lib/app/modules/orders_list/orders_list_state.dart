import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:mapalus_flutter_commons/models/models.dart';

part 'orders_list_state.freezed.dart';

@freezed
abstract class OrdersListState with _$OrdersListState {
  const factory OrdersListState({
    @Default([]) List<OrderApp> orders,
    @Default(true) bool loading,
  }) = _OrdersListState;
}
