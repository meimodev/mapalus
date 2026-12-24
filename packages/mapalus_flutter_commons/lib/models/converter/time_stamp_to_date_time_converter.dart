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
