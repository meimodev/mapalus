import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:mapalus_flutter_commons/models/converter/converter.dart';
import 'package:mapalus_flutter_commons/shared/extensions/extensions.dart';

part 'voucher.freezed.dart';
part 'voucher.g.dart';

@freezed
abstract class Voucher with _$Voucher {
  // ignore: invalid_annotation_target
  @JsonSerializable(fieldRename: FieldRename.snake, explicitToJson: true)
  const factory Voucher({
    required String id,
    required String code,
    required double discount,
    @Default('') String description,
    @Default(0) double minimumOrder,
    @Default(0) double maximumDiscount,
    @Default(true) bool isActive,
    @TimestampToDateTimeConverter() DateTime? expiresAt,
  }) = _Voucher;

  factory Voucher.fromJson(Map<String, Object?> json) =>
      _$VoucherFromJson(json);
}

extension XVoucher on Voucher {
  String get title => description.isNotEmpty
      ? description
      : 'Diskon ${(discount * 100).toStringAsFixed(0)}%';

  String get expiry =>
      expiresAt == null ? 'Tanpa kedaluwarsa' : 'Berakhir ${expiresAt!.ddMmmm}';
}
