import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:intl/intl.dart';
import 'package:mapalus_flutter_commons/models/converter/converter.dart';

part 'balance.freezed.dart';
part 'balance.g.dart';

/// The fees and the switch, in `app_config`. Each order keeps the values it was placed with (ADR-0014).
@freezed
abstract class BalanceSettings with _$BalanceSettings {
  // ignore: invalid_annotation_target
  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory BalanceSettings({
    @Default(false) bool active,
    @Default(0) double serviceFee,

    /// A fraction of the food price: 0.15 is 15%.
    @Default(0) double commissionRate,
  }) = _BalanceSettings;

  factory BalanceSettings.fromJson(Map<String, Object?> json) =>
      _$BalanceSettingsFromJson(json);
}

extension XBalanceSettings on BalanceSettings {
  /// What an order placed now pays.
  double get chargedServiceFee => active ? serviceFee : 0;

  String get commissionPercent => formatPercent(commissionRate);
}

/// 0.15 as "15" and 0.125 as "12,5".
String formatPercent(double rate) =>
    NumberFormat('0.##', 'id').format(rate * 100);

@JsonEnum(fieldRename: FieldRename.screamingSnake)
enum BalanceKind {
  topUp('Isi saldo'),
  claim('Ambil pesanan'),
  release('Pesanan dilepas'),
  unpaidReturn('Pesanan tidak dibayar'),
  unpaidDelivery('Ongkir pesanan tidak dibayar'),
  sale('Penjualan'),
  commission('Komisi Mapalus'),
  payout('Transfer ke rekening'),
  correction('Koreksi');

  const BalanceKind(this.label);
  final String label;
}

/// One line of a courier's or shop's balance. Never changed: a mistake is put right with a new line.
@freezed
abstract class BalanceEntry with _$BalanceEntry {
  // ignore: invalid_annotation_target
  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory BalanceEntry({
    required String id,
    required BalanceKind kind,
    required double amount,
    String? driverId,
    String? partnerId,
    String? orderId,
    int? orderNumber,
    @Default('') String reference,
    @Default('') String note,
    String? recordedBy,
    @TimestampToDateTimeConverter() required DateTime createdAt,
  }) = _BalanceEntry;

  factory BalanceEntry.fromJson(Map<String, Object?> json) =>
      _$BalanceEntryFromJson(json);
}
