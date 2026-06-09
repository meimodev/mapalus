import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:mapalus_flutter_commons/models/converter/converter.dart';
import 'package:mapalus_flutter_commons/shared/enums.dart';
import 'package:mapalus_flutter_commons/shared/extensions/extensions.dart';

part 'delivery_time.freezed.dart';
part 'delivery_time.g.dart';

@freezed
abstract class DeliveryTime with _$DeliveryTime {
  // ignore: invalid_annotation_target
  @JsonSerializable(fieldRename: FieldRename.snake, explicitToJson: true)
  const factory DeliveryTime({
    required String id,
    required bool available,
    required double discount,
    required DeliveryTimeName name,
    @StringHourToDateTimeConverter() required DateTime start,
    @StringHourToDateTimeConverter() required DateTime end,
  }) = _DeliveryTime;

  factory DeliveryTime.fromJson(Map<String, Object?> json) =>
      _$DeliveryTimeFromJson(json);
}

extension XDeliveryTime on DeliveryTime {
  bool get isNow => name == DeliveryTimeName.now;

  /// `08:00–11:00`
  String get window => '${start.HHmm}–${end.HHmm}';

  /// The concrete datetime this slot resolves to: now-slot → [from]; scheduled →
  /// today at [start] if the window hasn't ended yet, otherwise tomorrow at
  /// [start]. There is no scheduling beyond the next occurrence.
  DateTime nextOccurrence([DateTime? from]) {
    final now = from ?? DateTime.now();
    if (isNow) return now;
    final endToday = DateTime(
      now.year,
      now.month,
      now.day,
      end.hour,
      end.minute,
    );
    final base = now.isAfter(endToday)
        ? now.add(const Duration(days: 1))
        : now;
    return DateTime(base.year, base.month, base.day, start.hour, start.minute);
  }

  /// Whether [nextOccurrence] falls on the day after [from].
  bool fallsTomorrow([DateTime? from]) {
    final now = from ?? DateTime.now();
    final occ = nextOccurrence(now);
    final today = DateTime(now.year, now.month, now.day);
    final occDay = DateTime(occ.year, occ.month, occ.day);
    return occDay.isAfter(today);
  }
}
