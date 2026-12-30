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

    /// The bank account couriers and shops transfer to when they top up. Empty until an admin fills it in.
    @Default('') String bank,
    @Default('') String accountNumber,
    @Default('') String accountOwner,
  }) = _BalanceSettings;

  factory BalanceSettings.fromJson(Map<String, Object?> json) =>
      _$BalanceSettingsFromJson(json);
}

extension XBalanceSettings on BalanceSettings {
  /// What an order placed now pays.
  double get chargedServiceFee => active ? serviceFee : 0;

  /// Without an account to transfer to, nobody can top up.
  bool get canTopUp =>
      bank.isNotEmpty && accountNumber.isNotEmpty && accountOwner.isNotEmpty;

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
  withdrawal('Penarikan saldo'),
  withdrawalReturn('Penarikan dikembalikan'),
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

@JsonEnum(fieldRename: FieldRename.screamingSnake)
enum WithdrawalStatus {
  /// Taken from the balance, and waits for an admin.
  pending,

  /// An admin agreed, and it is on its way.
  approved,
  paid,
  rejected;

  bool get isOpen => this == pending || this == approved;
}

/// A courier's or shop's request to have their balance transferred to their bank account (ADR-0019).
@freezed
abstract class Withdrawal with _$Withdrawal {
  // ignore: invalid_annotation_target
  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory Withdrawal({
    required String id,
    String? driverId,
    String? partnerId,

    /// Of the courier or shop, when they asked. Empty once they have deleted their account.
    @Default('') String name,
    @Default('') String phone,
    required double amount,
    @Default('') String bank,
    @Default('') String accountNumber,
    @Default('') String accountOwner,
    required WithdrawalStatus status,

    /// Of the bank transfer, once paid.
    @Default('') String reference,

    /// Why it was rejected.
    @Default('') String reason,

    /// Whether whoever asked has read how it ended.
    @Default(false) bool seen,
    @TimestampToDateTimeConverter() DateTime? settledAt,
    @TimestampToDateTimeConverter() required DateTime createdAt,
  }) = _Withdrawal;

  factory Withdrawal.fromJson(Map<String, Object?> json) =>
      _$WithdrawalFromJson(json);
}

@JsonEnum(fieldRename: FieldRename.screamingSnake)
enum TopUpStatus { pending, confirmed, rejected }

/// A courier's or shop's request to add money they have transferred to Mapalus to their balance (ADR-0020).
@freezed
abstract class TopUp with _$TopUp {
  /// What one top-up can be.
  static const double least = 50000, most = 1000000;

  // ignore: invalid_annotation_target
  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory TopUp({
    required String id,
    String? driverId,
    String? partnerId,

    /// Of the courier or shop, when they asked. Empty once they have deleted their account.
    @Default('') String name,
    @Default('') String phone,
    required double amount,
    required TopUpStatus status,

    /// Why it was rejected.
    @Default('') String reason,

    /// Whether whoever asked has read how it ended.
    @Default(false) bool seen,
    @TimestampToDateTimeConverter() DateTime? settledAt,
    @TimestampToDateTimeConverter() required DateTime createdAt,
  }) = _TopUp;

  factory TopUp.fromJson(Map<String, Object?> json) => _$TopUpFromJson(json);
}
