import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';

class ProductTypeConverter implements JsonConverter<ProductType?, String?> {
  const ProductTypeConverter();

  @override
  ProductType? fromJson(String? json) {
    if (json == null) return null;
    switch (json) {
      case 'FOOD':
        return ProductType.food;
      case 'GROCERY':
      case 'GORCERY':
        return ProductType.grocery;
      case 'LAUNDRY':
        return ProductType.laundry;
      default:
        return null;
    }
  }

  @override
  String? toJson(ProductType? object) {
    return switch (object) {
      ProductType.food => 'FOOD',
      ProductType.grocery => 'GROCERY',
      ProductType.laundry => 'LAUNDRY',
      null => null,
    };
  }
}
