import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:mapalus_flutter_commons/models/models.dart';

part 'order_detail_state.freezed.dart';

@freezed
abstract class OrderDetailState with _$OrderDetailState {
  const factory OrderDetailState({
    OrderApp? order,
    @Default(true) bool loading,
    UserApp? orderBy,
  }) = _OrderDetailState;
}
