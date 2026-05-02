import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:mapalus_flutter_commons/models/models.dart';

part 'orders_state.freezed.dart';

@freezed
abstract class HomeOrdersState with _$HomeOrdersState {
  const factory HomeOrdersState({
    @Default([]) List<OrderApp> orders,
    @Default(true) bool loading,
  }) = _HomeOrdersState;
}
