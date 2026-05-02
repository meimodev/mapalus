import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:mapalus_flutter_commons/models/models.dart';

part 'ordering_state.freezed.dart';

@freezed
abstract class OrderingState with _$OrderingState {
  const factory OrderingState({
    required OrderApp order,
    @Default(true) bool isLoading,
  }) = _OrderingState;
}
