import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:mapalus_flutter_commons/models/models.dart';
import 'package:mapalus_flutter_commons/shared/enums.dart';

part 'order_delivery.freezed.dart';
part 'order_delivery.g.dart';

/// True when [date] falls on a later day than today.
bool _isTomorrow(DateTime date) {
  final now = DateTime.now();
  return DateTime(
    date.year,
    date.month,
    date.day,
  ).isAfter(DateTime(now.year, now.month, now.day));
}

/// Full label for a chosen slot: `Antar sekarang` for the now-slot, otherwise
/// `Hari ini · Pagi · 08:00–11:00` / `Besok · …`.
String slotLabel(DeliveryTime time, DateTime date) {
  if (time.isNow) return 'Antar sekarang';
  final day = _isTomorrow(date) ? 'Besok' : 'Hari ini';
  return '$day · ${time.name.translate} · ${time.window}';
}

extension XOrderDelivery on OrderDelivery {
  String get deliveryTimeLabel => slotLabel(selectedTime, selectedDate);

  /// Compact label for chips/lists. `Sekarang`, `Pagi`, `Besok Pagi`.
  String get deliveryTimeShort {
    if (selectedTime.isNow) return 'Sekarang';
    final prefix = _isTomorrow(selectedDate) ? 'Besok ' : '';
    return '$prefix${selectedTime.name.translate}';
  }
}

@freezed
abstract class OrderDelivery with _$OrderDelivery {
  // ignore: invalid_annotation_target
  @JsonSerializable(fieldRename: FieldRename.snake, explicitToJson: true)
  const factory OrderDelivery({
    required String id,
    required String orderId,
    required double weight,
    required double price,
    required double distance,
    required DeliveryStatus status,
    required DeliveryTime selectedTime,
    @TimestampToDateTimeConverter() required DateTime selectedDate,
    @TimestampToDateTimeConverter() required DateTime lastUpdate,
    required Location destination,
    UserApp? deliverBy,
  }) = _OrderDelivery;

  factory OrderDelivery.fromJson(Map<String, Object?> json) =>
      _$OrderDeliveryFromJson(json);
}
