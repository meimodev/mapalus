import 'package:json_annotation/json_annotation.dart';

/// Postgres `timestamptz`. Always sent as UTC: without an offset the server would shift it by the
/// phone's time zone.
class TimestampToDateTimeConverter implements JsonConverter<DateTime, String> {
  const TimestampToDateTimeConverter();

  @override
  DateTime fromJson(String json) => DateTime.parse(json).toLocal();

  @override
  String toJson(DateTime date) => date.toUtc().toIso8601String();
}

/// Postgres `date`. Never converted to UTC, which would move a birthday to the day before.
class DateOnlyConverter implements JsonConverter<DateTime, String> {
  const DateOnlyConverter();

  @override
  DateTime fromJson(String json) => DateTime.parse(json);

  @override
  String toJson(DateTime date) => DateTime.utc(
    date.year,
    date.month,
    date.day,
  ).toIso8601String().substring(0, 10);
}
