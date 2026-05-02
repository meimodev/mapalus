import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:mapalus_flutter_commons/models/models.dart';

part 'product_detail_state.freezed.dart';

@freezed
abstract class ProductDetailState with _$ProductDetailState {
  const factory ProductDetailState({
    Product? product,
    @Default(true) bool isAvailable,
    @Default(false) bool isCustomPrice,
    @Default(false) bool saving,
    @Default(false) bool loading,
    @Default(false) bool adding,
    @Default('') String errorTextType,
    @Default('') String errorTextName,
    @Default('') String errorTextImage,
    @Default('') String errorTextDescription,
    @Default('') String errorTextPrice,
    @Default('') String errorTextUnit,
    @Default('') String errorTextWeight,
    @Default('') String errorTextCategory,
    @Default('') String errorTextStatus,
  }) = _ProductDetailState;
}
