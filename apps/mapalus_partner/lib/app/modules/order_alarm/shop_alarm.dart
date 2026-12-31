import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_partner/app/modules/order_alarm/order_alarm_screen.dart';
import 'package:mapalus_partner/app/modules/order_detail/order_detail_controller.dart';
import 'package:mapalus_partner/app/modules/order_detail/widgets/order_decision_sheets.dart';
import 'package:mapalus_partner/app/widgets/widgets.dart';

/// A new order at the shop: accept it, or reject it with a reason.
class ShopAlarm extends ConsumerStatefulWidget {
  const ShopAlarm({super.key, required this.data});
  final Map<String, dynamic> data;

  @override
  ConsumerState<ShopAlarm> createState() => _ShopAlarmState();
}

class _ShopAlarmState extends AlarmState<ShopAlarm> {
  static const _maxItems = 5;

  @override
  Map<String, dynamic> get data => widget.data;
  late final _id = data['order_id'] as String;

  int? _ready;

  /// With the reason sheet open, their own rejection is not somebody else's answer.
  bool _choosing = false;

  Future<void> _accept() async {
    await answer((repo) => repo.acceptOrder(_id, readyMinutes: _ready));
    // No unlocking: the next order may ring already. The details wait behind the lock screen.
    await AlarmWindow.leave();
    if (mounted) context.pushReplacement('/order-detail', extra: _id);
  }

  Future<void> _reject(OrderApp order) async {
    _choosing = true;
    await silence();
    if (!mounted) return;
    wait(const Duration(minutes: 3));
    if (await showRejectSheet(context, order)) return leave();
    if (!mounted) return;
    _choosing = false;
    _check(ref.read(orderDetailProvider(_id)));
  }

  void _check(AsyncValue<OrderApp> order) {
    if (!answered &&
        !_choosing &&
        order.hasValue &&
        order.requireValue.status != OrderStatus.placed) {
      tooLate();
    }
  }

  @override
  Widget build(BuildContext context) {
    final order = ref.watch(orderDetailProvider(_id));
    ref.listen(orderDetailProvider(_id), (_, now) => _check(now));

    return frame(
      title: 'Pesanan baru',
      goneText: 'Pesanan sudah dijawab di HP lain, atau dibatalkan pelanggan.',
      facts: (context) => _facts(context, order),
      actions: [
        if (order.value case final order?
            when order.delivery?.selectedTime.isNow ?? false)
          ReadyTime(
            partnerId: order.partnerId,
            minutes: _ready,
            onChanged: (minutes) => setState(() => _ready = minutes),
          ),
        AsyncButton(label: 'Terima & panggil kurir', action: _accept),
        MButton(
          label: 'Tolak',
          variant: MButtonVariant.secondary,
          full: true,
          onPressed: order.hasValue ? () => _reject(order.requireValue) : null,
        ),
      ],
    );
  }

  List<Widget> _facts(BuildContext context, AsyncValue<OrderApp> async) {
    final order = async.value;
    if (order == null) {
      return [
        Text(
          data['body'] as String? ?? '',
          style: context.text.h1,
          textAlign: TextAlign.center,
        ),
      ];
    }
    final quiet = context.text.bodyLg.copyWith(color: context.colors.inkLo);
    final more = order.products.length - _maxItems;
    return [
      AlarmAmount(order.shopIncome, label: 'Pendapatan toko'),
      for (final item in order.products.take(_maxItems))
        Text(item.label, style: context.text.h3, textAlign: TextAlign.center),
      if (more > 0)
        Text('+$more produk lain', style: quiet, textAlign: TextAlign.center),
      Gap.h12,
      if (order.delivery case final delivery?)
        Text(
          delivery.deliveryTimeLabel,
          style: quiet,
          textAlign: TextAlign.center,
        ),
      // Not the note itself: it can say where the customer lives.
      if (order.note.isNotEmpty)
        Text(
          'Ada catatan dari pelanggan',
          style: quiet,
          textAlign: TextAlign.center,
        ),
    ];
  }
}
