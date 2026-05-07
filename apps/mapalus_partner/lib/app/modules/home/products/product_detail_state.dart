import 'dart:io';

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:mapalus_flutter_commons/models/models.dart';

part 'product_detail_state.freezed.dart';

enum ProductDetailMode { add, view, edit }

@freezed
abstract class ProductDetailState with _$ProductDetailState {
  const factory ProductDetailState({
    @Default(Product()) Product product,
    @Default(ProductDetailMode.view) ProductDetailMode mode,
    @Default(false) bool isSaving,
    @Default(false) bool isUploadingImage,
    String? errorMessage,
    @Default([]) List<String> categories,
    File? imageFile,
  }) = _ProductDetailState;
}
