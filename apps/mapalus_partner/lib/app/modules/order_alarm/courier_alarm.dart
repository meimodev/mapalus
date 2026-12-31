import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_partner/app/modules/kurir/kurir_controller.dart';
import 'package:mapalus_partner/app/modules/mode_gate/mode_gate_screen.dart';
import 'package:mapalus_partner/app/modules/order_alarm/order_alarm_screen.dart';
import 'package:mapalus_partner/app/widgets/widgets.dart';

/// An order that needs a kurir now: take it or not. The best kurir gets it first, alone. ADR-0021.
class CourierAlarm extends ConsumerStatefulWidget {
  const CourierAlarm({super.key, required this.data});
  final Map<String, dynamic> data;

  @override
  ConsumerState<CourierAlarm> createState() => _CourierAlarmState();
}

class _CourierAlarmState extends AlarmState<CourierAlarm> {
  @override
  Map<String, dynamic> get data => widget.data;
  late final _id = data['order_id'] as String;

  /// Null until it is read.
  PoolOrder? _order;

  @override
  void initState() {
    super.initState();
    _read();
  }

  /// Not from the live pool: after a night in the background that is still the one of yesterday.
  Future<void> _read() async {
    try {
      final pool = await ref.read(orderRepoProvider).readDriverPool();
      if (!mounted) return;
      final order = pool.where((order) => order.id == _id).firstOrNull;
      if (order == null) return await tooLate();
      setState(() => _order = order);
    } catch (_) {
      // The push already says the shop and the ongkir, and the claim is checked by the database.
    }
  }

  Future<void> _take() async {
    final mode = ref.read(partnerModeProvider.notifier);
    if (!await answer((repo) => repo.claimOrder(_id))) return tooLate();
    await mode.select(PartnerMode.kurir); // or the trip hides behind the choice
    // The trip shows the customer: first the phone must be unlocked.
    await AlarmWindow.unlock();
    if (!mounted) return;
    ref.read(kurirTabProvider.notifier).open(0);
    context.go('/');
  }

  Future<void> _decline() async {
    try {
      await answer((repo) => repo.declineOrder(_id));
    } catch (_) {
      // It rings again, and they can decline it then.
    }
    await leave();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(kurirPoolProvider, (before, now) {
      bool has(AsyncValue<List<PoolOrder>>? pool) =>
          pool?.value?.any((order) => order.id == _id) ?? false;
      if (!answered && has(before) && !has(now)) tooLate();
    });

    return frame(
      title: 'Pesanan perlu kurir',
      goneText: 'Kurir lain lebih cepat, atau pesanan dibatalkan.',
      facts: _facts,
      actions: [
        AsyncButton(label: 'Ambil pesanan', action: _take),
        AsyncButton(
          label: 'Tolak',
          variant: MButtonVariant.secondary,
          action: _decline,
        ),
      ],
    );
  }

  List<Widget> _facts(BuildContext context) {
    final order = _order;
    if (order == null) {
      return [
        Text(
          data['body'] as String? ?? '',
          style: context.text.h1,
          textAlign: TextAlign.center,
        ),
      ];
    }
    return [
      AlarmAmount(order.deliveryFee, label: 'Ongkir'),
      Text(
        order.partnerName.isEmpty ? 'Pesanan' : order.partnerName,
        style: context.text.h1,
        textAlign: TextAlign.center,
      ),
      Gap.h4,
      for (final fact in [
        if (order.joins case final number?) 'Satu jalan dengan #$number',
        ?order.partnerLocation?.place,
        if (order case PoolOrder(
          :final selectedTime?,
          :final selectedDate?,
        ) when !selectedTime.isNow)
          slotLabel(selectedTime, selectedDate),
        if (order.readyAt case final at?) 'Pesanan ${readyLabel(at)}',
        if (order.distance case final km?)
          'Diantar ${km.toStringAsFixed(1)} km dari toko',
      ])
        Text(
          fact,
          style: context.text.bodyLg.copyWith(color: context.colors.inkLo),
          textAlign: TextAlign.center,
        ),
      if (order.amount > 0) ...[
        Gap.h12,
        Text(
          'Dipotong dari saldo ${order.amount.formatNumberToCurrency()}',
          style: context.text.bodyMedium,
          textAlign: TextAlign.center,
        ),
      ],
    ];
  }
}
