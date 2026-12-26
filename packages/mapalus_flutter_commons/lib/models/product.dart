import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:mapalus_flutter_commons/models/converter/converter.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';

part 'product.freezed.dart';
part 'product.g.dart';

@freezed
abstract class Product with _$Product {
  // ignore: invalid_annotation_target
  @JsonSerializable(fieldRename: FieldRename.snake, explicitToJson: true)
  const factory Product({
    @Default('') String category,
    @Default(false) bool customPrice,
    @Default('') String description,
    @Default('') String id,
    @Default('') String image,
    @Default(0) double minimumPrice,
    @Default('') String name,
    @Default('') String partnerId,
    @Default(0) double price,
    ProductStatus? status,
    @ProductTypeConverter() ProductType? type,
    ProductUnit? unit,
    @Default(0) double weight,
    @Default('') String partnerName,
    @Default(0) int stockCount,

    /// Average of the stars customers gave it, 0 before the first. Only the database sets it.
    @Default(0) double rating,
    @TimestampToDateTimeConverter() DateTime? createdAt,
  }) = _Product;

  factory Product.fromJson(Map<String, Object?> json) =>
      _$ProductFromJson(json);
}

extension XProduct on Product {
  /// How many can be ordered, or null for no limit: laundry is a service and has no stock.
  int? get stock => type == ProductType.laundry ? null : stockCount;

  bool hasStockFor(double quantity) => stock == null || quantity <= stock!;

  bool get canBeOrdered =>
      status == ProductStatus.available && (stock == null || stock! > 0);
}
