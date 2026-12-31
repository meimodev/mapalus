import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:mapalus_flutter_commons/models/models.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';

part 'driver.freezed.dart';
part 'driver.g.dart';

/// A kurir (delivery driver) — the identity that fulfills another merchant's
/// food/laundry order. Distinct from a [Partner] (a merchant): a Driver carries
/// no menu. See CONTEXT.md "Pengantaran lewat kurir". A Driver doc is the
/// aggregation target for the consumer's driver rating.
@freezed
abstract class Driver with _$Driver {
  // ignore: invalid_annotation_target
  @JsonSerializable(fieldRename: FieldRename.snake, explicitToJson: true)
  const factory Driver({
    required String id,
    required String name,
    @Default('') String phone,
    @Default('') String image,
    @Default('') String vehicle,
    @Default('') String plate,

    /// Where their money goes. Empty for a kurir who signed up before it was asked for.
    @Default('') String bank,
    @Default('') String accountNumber,
    @Default('') String accountOwner,
    @Default(DriverStatus.pending) DriverStatus status,
    @Default(0) double rating,

    /// Whether orders that need a kurir now ring on this kurir's phone.
    @Default(false) bool onDuty,

    /// One of Mapalus' own kurir: rings only when no other takes the order, whatever [onDuty] says.
    @Default(false) bool isBackup,
    @TimestampToDateTimeConverter() required DateTime createdAt,
    // Verification decision provenance — stamped by the database when
    // an admin approves/suspends. Null while `pending` (and on drivers decided
    // before this field existed). See ADR-0008 "Courier verification history".
    @TimestampToDateTimeConverter() DateTime? decidedAt,
    @Default('') String decidedBy,
  }) = _Driver;

  factory Driver.fromJson(Map<String, Object?> json) => _$DriverFromJson(json);
}
