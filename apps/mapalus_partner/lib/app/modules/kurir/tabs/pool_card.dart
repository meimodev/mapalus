import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_partner/app/modules/balance/balance.dart';
import 'package:mapalus_partner/app/modules/kurir/kurir_controller.dart';
import 'package:mapalus_partner/app/modules/kurir/tabs/trip_parts.dart';
import 'package:mapalus_partner/app/widgets/widgets.dart';

/// An order without a kurir, to take or to top up for.
class PoolCard extends ConsumerWidget {
  const PoolCard({
    super.key,
    required this.order,
    this.onClaimed,
    required this.onTopUp,
  });
  final PoolOrder order;
  final VoidCallback? onClaimed;
  final VoidCallback onTopUp;

  static const _maxItems = 2;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final balance = ref.watch(myBalanceProvider).value;
    // Not known yet: let them try, the database refuses it if the balance is too low.
    final tooLow = balance != null && !covers(balance.amount, order);
    final quiet = context.text.small.copyWith(color: context.colors.inkLo);

    return MCard(
      padding: EdgeInsets.all(BaseSize.w16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (order case PoolOrder(
                :final selectedTime?,
                :final selectedDate?,
              ))
                Expanded(
                  child: Text(
                    slotLabel(selectedTime, selectedDate),
                    style: context.text.bodyStrong.copyWith(
                      color: context.colors.brandInk,
                    ),
                  ),
                )
              else
                const Spacer(),
              Gap.w12,
              if (order.number > 0)
                Text('#${order.number}', style: quiet.tabular),
            ],
          ),
          Gap.h8,
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  order.partnerName.isEmpty ? 'Pesanan' : order.partnerName,
                  style: context.text.h3,
                ),
              ),
              Gap.w12,
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    order.deliveryFee.formatBalance(),
                    style: context.text.displayMd.tabular.copyWith(
                      fontSize: 20.sp,
                      height: 24 / 20,
                      letterSpacing: 0,
                    ),
                  ),
                  Text('Ongkir', style: quiet),
                ],
              ),
            ],
          ),
          Gap.h12,
          if (order.partnerLocation case final shop?)
            TripStop(
              icon: Icons.trip_origin_rounded,
              active: true,
              label: [
                'Ambil di toko',
                if (order.readyAt case final at?) readyLabel(at),
              ].join(' · '),
              location: shop,
              next: order.distance != null,
            ),
          if (order.distance case final km?)
            TripStop(
              icon: Icons.location_on_rounded,
              label: 'Antar ke pelanggan',
              text: '${km.toStringAsFixed(1)} km dari toko',
            ),
          if (order.products.isNotEmpty)
            TripStop(
              icon: Icons.shopping_bag_outlined,
              label: [
                'Bawaan',
                if (order.weight case final grams? when grams > 0)
                  grams.toKilogram(accurate: true),
              ].join(' · '),
              text: [
                ...order.products.take(_maxItems).map((item) => item.label),
                if (order.products.length > _maxItems)
                  '+${order.products.length - _maxItems} produk lain',
              ].join('\n'),
            ),
          if (order.total > 0) ...[
            Gap.h4,
            Divider(color: context.colors.border, height: 1),
            Gap.h12,
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Figure(
                    label: 'Tagih pelanggan',
                    value: order.total.formatBalance(),
                  ),
                ),
                if (order.amount > 0) ...[
                  Gap.w12,
                  Expanded(
                    child: Figure(
                      label: 'Dipotong dari saldo',
                      value: order.amount.formatBalance(),
                    ),
                  ),
                ],
              ],
            ),
          ],
          if (tooLow)
            Text(
              'Saldo kurang ${(order.amount - balance.amount).formatNumberToCurrency()}',
              style: context.text.bodyStrong, // not red: often every card
            ),
          Gap.h12,
          if (tooLow)
            MButton(
              label: 'Isi saldo',
              variant: MButtonVariant.secondary,
              full: true,
              onPressed: onTopUp,
            )
          else
            AsyncButton(
              label: 'Ambil',
              action: () async {
                final messenger = ScaffoldMessenger.of(context);
                if (await ref.read(orderRepoProvider).claimOrder(order.id)) {
                  onClaimed?.call();
                  return;
                }
                messenger.showSnackBar(
                  const SnackBar(
                    content: Text('Pesanan sudah diambil kurir lain.'),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}
