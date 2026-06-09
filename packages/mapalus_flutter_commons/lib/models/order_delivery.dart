import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:mapalus_flutter_commons/models/models.dart';
import 'package:mapalus_flutter_commons/shared/enums.dart';

part 'order_delivery.freezed.dart';
part 'order_delivery.g.dart';

extension XOrderDelivery on OrderDelivery {
  /// True when [selectedDate] falls on a later day than today.
  bool get _isTomorrow {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final selDay = DateTime(
      selectedDate.year,
      selectedDate.month,
      selectedDate.day,
    );
    return selDay.isAfter(today);
  }

  /// Full label for the chosen slot, derived from [selectedTime] +
  /// [selectedDate]. `Antar sekarang` for the now-slot, otherwise
  /// `Hari ini · Pagi · 08:00–11:00` / `Besok · …`.
  String get deliveryTimeLabel {
    if (selectedTime.isNow) return 'Antar sekarang';
    final day = _isTomorrow ? 'Besok' : 'Hari ini';
    return '$day · ${selectedTime.name.translate} · ${selectedTime.window}';
  }

  /// Compact label for chips/lists. `Sekarang`, `Pagi`, `Besok Pagi`.
  String get deliveryTimeShort {
    if (selectedTime.isNow) return 'Sekarang';
    final prefix = _isTomorrow ? 'Besok ' : '';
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
