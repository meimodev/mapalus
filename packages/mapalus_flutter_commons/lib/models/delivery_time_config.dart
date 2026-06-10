import 'package:mapalus_flutter_commons/models/delivery_time.dart';
import 'package:mapalus_flutter_commons/shared/enums.dart';

/// Admin-facing config for the delivery slots, read from `delivery_time/config`.
///
/// This is the *config* shape — distinct from the runtime [DeliveryTime] snapshot
/// frozen onto orders. [toDeliveryTimes] is the translation layer: it expands the
/// keyed slot map into runtime [DeliveryTime]s, synthesizing the `now` slot's
/// window from [operatingOpenMinutes]/[operatingCloseMinutes].
///
/// See docs/adr/0001-delivery-slot-config.md.
class DeliveryTimeConfig {
  const DeliveryTimeConfig({
    required this.operatingOpenMinutes,
    required this.operatingCloseMinutes,
    required this.slots,
  });

  /// Operating-hours band, as minutes since midnight. Governs the `now` slot,
  /// which has no window of its own.
  final int operatingOpenMinutes;
  final int operatingCloseMinutes;
  final List<DeliverySlotConfig> slots;

  static const _keyToName = <String, DeliveryTimeName>{
    'now': DeliveryTimeName.now,
    'morning': DeliveryTimeName.morning,
    'noon': DeliveryTimeName.noon,
    'afternoon': DeliveryTimeName.afternoon,
  };

  factory DeliveryTimeConfig.fromJson(Map<String, dynamic> json) {
    final hours = Map<String, dynamic>.from(
      json['operating_hours'] as Map? ?? const {},
    );
    final rawSlots = Map<String, dynamic>.from(
      json['slots'] as Map? ?? const {},
    );

    final slots = <DeliverySlotConfig>[];
    for (final entry in rawSlots.entries) {
      final name = _keyToName[entry.key];
      if (name == null) continue; // ignore unknown keys
      final slot = Map<String, dynamic>.from(entry.value as Map);
      slots.add(
        DeliverySlotConfig(
          name: name,
          enabled: slot['enabled'] as bool? ?? true,
          discount: (slot['discount'] as num?)?.toDouble() ?? 0,
          startMinutes: _minutes(slot['start'] as String?),
          endMinutes: _minutes(slot['end'] as String?),
        ),
      );
    }
    // Stable order: now, morning, noon, afternoon.
    slots.sort((a, b) => a.name.index.compareTo(b.name.index));

    return DeliveryTimeConfig(
      operatingOpenMinutes: _minutes(hours['open'] as String?) ?? 8 * 60,
      operatingCloseMinutes: _minutes(hours['close'] as String?) ?? 19 * 60,
      slots: slots,
    );
  }

  /// Built-in resilience floor used when the Firestore doc is missing or
  /// unparseable — the feature degrades to sane defaults instead of dead tabs.
  factory DeliveryTimeConfig.fallback() => const DeliveryTimeConfig(
    operatingOpenMinutes: 8 * 60,
    operatingCloseMinutes: 19 * 60,
    slots: [
      DeliverySlotConfig(
        name: DeliveryTimeName.now,
        enabled: true,
        discount: 0,
      ),
      DeliverySlotConfig(
        name: DeliveryTimeName.morning,
        enabled: true,
        discount: 0.10,
        startMinutes: 8 * 60,
        endMinutes: 11 * 60,
      ),
      DeliverySlotConfig(
        name: DeliveryTimeName.noon,
        enabled: true,
        discount: 0,
        startMinutes: 11 * 60,
        endMinutes: 15 * 60,
      ),
      DeliverySlotConfig(
        name: DeliveryTimeName.afternoon,
        enabled: true,
        discount: 0.05,
        startMinutes: 15 * 60,
        endMinutes: 19 * 60,
      ),
    ],
  );

  /// Expands the config into runtime [DeliveryTime]s for the order-summary UI.
  ///
  /// Availability (`available`) is computed here — it is *buka* (open) AND
  /// *aktif* (enabled), not a stored flag:
  /// - `now`: enabled AND the clock is inside the operating-hours band.
  /// - scheduled: enabled only. Scheduled slots stay selectable all day; a passed
  ///   window rolls to its next occurrence (tomorrow) downstream.
  List<DeliveryTime> toDeliveryTimes([DateTime? clock]) {
    final now = clock ?? DateTime.now();
    final nowMinutes = now.hour * 60 + now.minute;
    final open =
        nowMinutes >= operatingOpenMinutes &&
        nowMinutes <= operatingCloseMinutes;

    return slots.map((slot) {
      final isNow = slot.name == DeliveryTimeName.now;
      final startMin = isNow ? operatingOpenMinutes : slot.startMinutes ?? 0;
      final endMin = isNow ? operatingCloseMinutes : slot.endMinutes ?? 0;
      return DeliveryTime(
        id: slot.name.name,
        available: isNow ? slot.enabled && open : slot.enabled,
        discount: slot.discount,
        name: slot.name,
        start: _at(now, startMin),
        end: _at(now, endMin),
      );
    }).toList();
  }

  /// Serializes back to the Firestore `delivery_time/config` shape. The inverse
  /// of [fromJson] — used by the admin console to persist slot edits.
  Map<String, dynamic> toJson() => {
    'operating_hours': {
      'open': _hhmm(operatingOpenMinutes),
      'close': _hhmm(operatingCloseMinutes),
    },
    'slots': {
      for (final slot in slots)
        slot.name.name: {
          'enabled': slot.enabled,
          'discount': slot.discount,
          if (slot.startMinutes != null) 'start': _hhmm(slot.startMinutes!),
          if (slot.endMinutes != null) 'end': _hhmm(slot.endMinutes!),
        },
    },
  };

  /// Returns a copy with one slot's *Aktif* (`enabled`) flag flipped — the
  /// admin kill-switch act.
  DeliveryTimeConfig withSlotEnabled(DeliveryTimeName name, bool enabled) =>
      DeliveryTimeConfig(
        operatingOpenMinutes: operatingOpenMinutes,
        operatingCloseMinutes: operatingCloseMinutes,
        slots: [
          for (final slot in slots)
            slot.name == name ? slot.copyWith(enabled: enabled) : slot,
        ],
      );

  static DateTime _at(DateTime day, int minutes) =>
      DateTime(day.year, day.month, day.day, minutes ~/ 60, minutes % 60);

  static String _hhmm(int minutes) =>
      '${(minutes ~/ 60).toString().padLeft(2, '0')}:'
      '${(minutes % 60).toString().padLeft(2, '0')}';

  static int? _minutes(String? hhmm) {
    if (hhmm == null) return null;
    final parts = hhmm.split(':');
    if (parts.length < 2) return null;
    return int.parse(parts[0]) * 60 + int.parse(parts[1]);
  }
}

/// One slot in [DeliveryTimeConfig]. Scheduled slots carry a window
/// ([startMinutes]/[endMinutes]); the `now` slot leaves them null and borrows the
/// operating-hours band.
class DeliverySlotConfig {
  const DeliverySlotConfig({
    required this.name,
    required this.enabled,
    required this.discount,
    this.startMinutes,
    this.endMinutes,
  });

  final DeliveryTimeName name;

  /// *Aktif* — admin kill-switch. A disabled slot is never offered.
  final bool enabled;

  /// Off-peak discount fraction applied to the delivery fee.
  final double discount;

  /// Window as minutes since midnight; null for the `now` slot.
  final int? startMinutes;
  final int? endMinutes;

  DeliverySlotConfig copyWith({bool? enabled, double? discount}) =>
      DeliverySlotConfig(
        name: name,
        enabled: enabled ?? this.enabled,
        discount: discount ?? this.discount,
        startMinutes: startMinutes,
        endMinutes: endMinutes,
      );
}
