import 'package:freezed_annotation/freezed_annotation.dart';

import '../shared/utils.dart';
import 'models.dart';

part 'partner.freezed.dart';
part 'partner.g.dart';

/// From when to when a shop is open on a day, as `08:00`, in Manado time.
typedef DayHours = ({String open, String close});

/// By [DateTime.weekday], less one.
const weekdayNames = [
  'Senin',
  'Selasa',
  'Rabu',
  'Kamis',
  'Jumat',
  'Sabtu',
  'Minggu',
];

@freezed
abstract class Partner with _$Partner {
  // ignore: invalid_annotation_target
  @JsonSerializable(fieldRename: FieldRename.snake, explicitToJson: true)
  const factory Partner({
    required String id,
    required String name,
    @Default('') String image,
    @Default('') String openHour,
    @Default('') String closeHour,

    /// Days that differ from [openHour] and [closeHour], by [DateTime.weekday]. Null is closed.
    @Default(<int, DayHours?>{}) Map<int, DayHours?> dayHours,

    /// Closed or opened by hand until [overrideUntil], whatever the hours say (ADR-0016).
    bool? openOverride,
    @TimestampToDateTimeConverter() DateTime? overrideUntil,
    Location? location,
    @Default('') String description,
    @Default('') String phone,
    @Default('') String category,
    @Default(true) bool isActive,
    @Default(0) double rating,

    /// How long it took to get the last order ready, as the shop said. Accepting an order changes it.
    @Default(10) int readyMinutes,
  }) = _Partner;

  factory Partner.fromJson(Map<String, Object?> json) =>
      _$PartnerFromJson(json);
}

final _hour = RegExp(r'^([01]?\d|2[0-3]):([0-5]\d)$');

/// The clock in Manado at [moment], whatever the phone's time zone.
DateTime manadoTime(DateTime moment) =>
    moment.toUtc().add(const Duration(hours: 8));

extension XPartner on Partner {
  /// Takes orders at [now]: the same rule as `private.shop_is_open` in the database, which decides.
  bool isOpenAt(DateTime now) =>
      isActive && (_byHand(now) ?? _windowAt(now) != null);

  /// Open for some of the time from [from] to [to]: the same rule as `private.shop_opens_between`.
  bool isOpenBetween(DateTime from, DateTime to) {
    if (!isActive) return false;
    var start = from;
    if (_byHand(from) case final byHand?) {
      if (byHand) return true;
      // Closed until the shop itself opens.
      if (overrideUntil == null) return false;
      start = overrideUntil!;
    }
    if (!start.isBefore(to)) return false;
    final (first, last) = (manadoTime(start), manadoTime(to));
    return [-1, 0, 1].any((days) {
      final window = _windowOn(first.add(Duration(days: days)));
      return window != null &&
          window.start.isBefore(last) &&
          window.end.isAfter(first);
    });
  }

  /// Whether an order placed at [now] can be delivered in [slot]. A closed shop takes orders for later.
  bool takesOrderFor(DeliveryTime slot, DateTime now) {
    if (!slot.available) return false;
    if (slot.isNow) return isOpenAt(now);
    final start = slot.nextOccurrence(now);
    return isOpenBetween(
      start.isAfter(now) ? start : now,
      start.add(slot.end.difference(slot.start)),
    );
  }

  /// Without hours a shop is open until it closes by hand.
  bool get hasHours =>
      dayHours.isNotEmpty || _hoursOf((open: openHour, close: closeHour));

  /// The hours on this [DateTime.weekday], as text.
  String hoursOn(int weekday) {
    final hours = _hoursOn(weekday);
    if (hours == null) return 'Tutup';
    return hours.open == hours.close
        ? 'Buka 24 jam'
        : '${hours.open} – ${hours.close}';
  }

  /// When its hours are on this [DateTime.weekday], in hours from midnight. An evening that goes past
  /// midnight ends on the next day.
  List<({double from, double to})> openPartsOn(int weekday) {
    double at(String hour) {
      final [h, m] = hour.split(':').map(int.parse).toList();
      return h + m / 60;
    }

    final before = _hoursOn(weekday == 1 ? 7 : weekday - 1);
    final hours = _hoursOn(weekday);
    return [
      if (before != null)
        if (at(before.close) case final to when to > 0 && to <= at(before.open))
          (from: 0, to: to),
      if (hours != null)
        (
          from: at(hours.open),
          to: at(hours.close) > at(hours.open) ? at(hours.close) : 24,
        ),
    ];
  }

  /// Whether the shop is open, and when that changes.
  String openStatus(DateTime now) {
    if (isOpenAt(now)) {
      final window = _byHand(now) == null ? _windowAt(now) : null;
      return window == null || window.allDay
          ? 'Buka'
          : 'Buka · tutup ${_clock(window.end)}';
    }
    final at = !isActive
        ? null
        : _byHand(now) == null
        ? _nextOpening(now)
        : switch (overrideUntil) {
            // The days may have changed since it was closed.
            final until? =>
              _windowAt(until) == null
                  ? _nextOpening(until)
                  : manadoTime(until),
            null => null,
          };
    if (at == null) return 'Tutup';
    final today = manadoTime(now);
    final days = DateTime.utc(
      at.year,
      at.month,
      at.day,
    ).difference(DateTime.utc(today.year, today.month, today.day)).inDays;
    final day = switch (days) {
      0 => '',
      1 => 'besok ',
      _ => '${weekdayNames[at.weekday - 1]} ',
    };
    return 'Tutup · buka $day${_clock(at)}';
  }

  static String _clock(DateTime time) =>
      '${'${time.hour}'.padLeft(2, '0')}:${'${time.minute}'.padLeft(2, '0')}';

  bool? _byHand(DateTime now) =>
      overrideUntil == null || overrideUntil!.isAfter(now)
      ? openOverride
      : null;

  static bool _hoursOf(DayHours hours) =>
      _hour.hasMatch(hours.open) && _hour.hasMatch(hours.close);

  DayHours? _hoursOn(int weekday) {
    final hours = dayHours.containsKey(weekday)
        ? dayHours[weekday]
        : (open: openHour, close: closeHour);
    return hours == null || _hoursOf(hours)
        ? hours
        : (open: '00:00', close: '00:00');
  }

  /// From the opening on [day] until the closing, which may be after midnight.
  ({DateTime start, DateTime end, bool allDay})? _windowOn(DateTime day) {
    final hours = _hoursOn(day.weekday);
    if (hours == null) return null;
    DateTime at(String hour) {
      final [h, m] = hour.split(':').map(int.parse).toList();
      return DateTime.utc(day.year, day.month, day.day, h, m);
    }

    final (start, end) = (at(hours.open), at(hours.close));
    return (
      start: start,
      end: end.isAfter(start) ? end : end.add(const Duration(days: 1)),
      allDay: end == start,
    );
  }

  ({DateTime start, DateTime end, bool allDay})? _windowAt(DateTime now) {
    final time = manadoTime(now);
    for (final daysAgo in [0, 1]) {
      final window = _windowOn(time.subtract(Duration(days: daysAgo)));
      if (window != null &&
          !time.isBefore(window.start) &&
          time.isBefore(window.end)) {
        return window;
      }
    }
    return null;
  }

  DateTime? _nextOpening(DateTime now) {
    final time = manadoTime(now);
    for (var days = 0; days <= 7; days++) {
      final start = _windowOn(time.add(Duration(days: days)))?.start;
      if (start != null && start.isAfter(time)) return start;
    }
    return null;
  }

  /// Kilometres in a straight line, as the ongkir counts them. Null without a map point:
  /// (0,0) means it was never set (ADR-0010).
  double? distanceKmTo(Location point) => switch (location) {
    null || Location(latitude: 0, longitude: 0) => null,
    final from => Utils.calculateDistance(
      originLatitude: from.latitude,
      originLongitude: from.longitude,
      destinationLatitude: point.latitude,
      destinationLongitude: point.longitude,
    ),
  };
}
