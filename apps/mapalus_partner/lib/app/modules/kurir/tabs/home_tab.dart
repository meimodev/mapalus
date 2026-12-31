import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_partner/app/modules/balance/balance.dart';
import 'package:mapalus_partner/app/modules/home/orders/orders_controller.dart';
import 'package:mapalus_partner/app/modules/kurir/kurir_controller.dart';
import 'package:mapalus_partner/app/modules/kurir/tabs/duty_button.dart';
import 'package:mapalus_partner/app/modules/kurir/tabs/pool_card.dart';
import 'package:mapalus_partner/app/modules/kurir/tabs/trip_parts.dart';
import 'package:mapalus_partner/app/modules/order_alarm/order_alarm.dart';
import 'package:mapalus_partner/app/modules/shop_hours/shop_hours_screen.dart';
import 'package:mapalus_partner/app/widgets/widgets.dart';

/// What the kurir does next: the trip at hand on the one dark card, or else the way to the queue.
class HomeTab extends ConsumerWidget {
  const HomeTab({
    super.key,
    required this.driver,
    required this.onOpenQueue,
    required this.onTopUp,
  });

  final Driver driver;
  final VoidCallback onOpenQueue;
  final VoidCallback onTopUp;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(minuteProvider); // "hari ini" ends at midnight
    final orders = ref.watch(kurirOrdersProvider);
    final mine = orders.value ?? const <OrderApp>[];
    // What is already in the bag goes first, then what was claimed first.
    final trips =
        [
          ...mine.where((o) => o.status == OrderStatus.inTransit),
          ...mine.where((o) => o.status == OrderStatus.claimed),
        ]..sort((a, b) {
          final step = b.status.index.compareTo(a.status.index);
          return step != 0
              ? step
              : (a.claimedAt ?? a.createdAt).compareTo(
                  b.claimedAt ?? b.createdAt,
                );
        });

    final pool = ref.watch(kurirPoolProvider).value ?? const [];
    final now = pool.where((order) => order.due).toList();

    return ScreenWrapper(
      padding: EdgeInsets.zero,
      child: ListView(
        padding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 24.h),
        children: [
          _Header(driver),
          Gap.h16,
          if (driver.onDuty || driver.isBackup) const AlarmPermissionCard(),
          const LocationCard(),
          const TopUpNotice(),
          const WithdrawalNotice(),
          if (!orders.hasValue)
            orders.hasError
                ? MCard(
                    child: Text(
                      AppException.messageOf(orders.error!),
                      style: context.text.body,
                    ),
                  )
                : const MSkeleton(height: 280, radius: 16)
          else if (trips.isEmpty) ...[
            if (now.isEmpty)
              _NoTrip(onOpenQueue: onOpenQueue, onTopUp: onTopUp),
          ] else ...[
            _TripCard(trips.first, lead: true),
            if (trips.length > 1) ...[
              Gap.h24,
              Text('Setelah itu', style: context.text.h3),
              for (final trip in trips.skip(1)) ...[Gap.h12, _TripCard(trip)],
            ],
          ],
          // Missed or declined, and still without a kurir.
          if (orders.hasValue && now.isNotEmpty) ...[
            if (trips.isNotEmpty) Gap.h24,
            Text('Butuh kurir sekarang', style: context.text.h3),
            for (final order in now) ...[
              Gap.h12,
              PoolCard(key: ValueKey(order.id), order: order, onTopUp: onTopUp),
            ],
          ],
          if (orders.hasValue) ...[
            Gap.h24,
            _Today(
              delivered: mine
                  .where((o) => isDelivered(o) && isToday(deliveredTime(o)))
                  .toList(),
              rating: driver.rating,
            ),
          ],
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.driver);
  final Driver driver;

  @override
  Widget build(BuildContext context) {
    final vehicle = [
      driver.vehicle,
      driver.plate,
    ].where((part) => part.isNotEmpty).join(' · ');
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(driver.name, style: context.text.h3),
              if (vehicle.isNotEmpty)
                Text(
                  vehicle,
                  style: context.text.small.copyWith(
                    color: context.colors.inkLo,
                  ),
                ),
            ],
          ),
        ),
        Gap.w12,
        // Theirs is no choice: they ring when nobody else takes the order.
        if (driver.isBackup)
          const MBadge(label: 'Kurir Mapalus', tone: MBadgeTone.brand)
        else
          DutyButton(on: driver.onDuty),
        Gap.w8,
        const SettingsGearButton(),
      ],
    );
  }
}

class _NoTrip extends ConsumerWidget {
  const _NoTrip({required this.onOpenQueue, required this.onTopUp});
  final VoidCallback onOpenQueue;
  final VoidCallback onTopUp;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pool = [...?ref.watch(kurirPoolProvider).value?.where((o) => !o.due)];
    final balance = ref.watch(myBalanceProvider).value?.amount;
    // The queue is no use then: every order in it asks for more.
    final broke =
        balance != null && !pool.any((order) => covers(balance, order));
    final next = broke ? onTopUp : onOpenQueue;
    if (pool.isEmpty) {
      return MCard(
        padding: EdgeInsets.all(BaseSize.w20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Belum ada pengantaran', style: context.text.h2),
            Gap.h4,
            Text(
              'Pesanan antar sekarang berdering di HP ini selama kamu siap. '
              'Pesanan untuk nanti ada di Antrean.',
              style: context.text.body.copyWith(color: context.colors.inkLo),
            ),
          ],
        ),
      );
    }
    return MCard(
      onTap: next,
      background: context.colors.brandTile,
      borderColor: context.colors.brand,
      padding: EdgeInsets.all(BaseSize.w20),
      child: OnBrandTile(
        builder: (context) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              broke ? 'Isi saldo dulu' : '${pool.length} pesanan terjadwal',
              style: context.text.displayMd.copyWith(
                color: context.colors.brand,
              ),
            ),
            Gap.h4,
            Text(
              broke
                  ? 'Saldo kamu ${balance.formatBalance()}, belum cukup untuk '
                        'pesanan yang menunggu.'
                  : 'Siapa cepat, dia dapat.',
              style: context.text.body,
            ),
            Gap.h16,
            MButton(
              label: broke ? 'Isi saldo' : 'Lihat antrean',
              full: true,
              onPressed: next,
            ),
          ],
        ),
      ),
    );
  }
}

/// One trip: where to go now, the two stops, what to collect, and the button that ends this step.
class _TripCard extends ConsumerWidget {
  const _TripCard(this.order, {this.lead = false});

  final OrderApp order;

  /// The trip at hand.
  final bool lead;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pickingUp = order.status == OrderStatus.claimed;
    final shop = pickingUp
        ? ref.watch(kurirShopProvider(order.partnerId))
        : null;
    final shopName = order.partnerName.isEmpty ? 'toko' : order.partnerName;
    final customer = order.orderBy.name.isEmpty
        ? 'pelanggan'
        : order.orderBy.name;
    final delivery = order.delivery;

    return MCard(
      padding: EdgeInsets.all(BaseSize.w16),
      background: lead ? context.colors.brandTile : null,
      borderColor: lead ? context.colors.brand : null,
      // Customer, phone number and items.
      onTap: () => context.pushNamed('order-detail', extra: order.id),
      child: OnBrandTile(
        active: lead,
        builder: (context) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    [
                      '#${order.number}',
                      if (delivery != null) delivery.deliveryTimeLabel,
                    ].join(' · '),
                    style: context.text.small.tabular.copyWith(
                      color: context.colors.inkLo,
                    ),
                  ),
                ),
                Gap.w8,
                Text(
                  'Detail',
                  style: context.text.small.copyWith(
                    color: context.colors.brandInk,
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: context.colors.brandInk,
                ),
              ],
            ),
            Gap.h4,
            Text(
              pickingUp ? 'Ambil di $shopName' : 'Antar ke $customer',
              style: context.text.h1.copyWith(
                color: lead ? context.colors.brand : null,
              ),
            ),
            Gap.h16,
            if (shop != null)
              TripStop(
                icon: Icons.trip_origin_rounded,
                active: true,
                label: [
                  'Toko',
                  if (order.readyAt case final at?) readyLabel(at),
                ].join(' · '),
                location: shop.value?.location,
                text: shop.isLoading
                    ? 'Memuat alamat…'
                    : 'Alamat toko belum tersedia.',
                next: delivery != null,
              )
            else
              TripStop(
                icon: Icons.check_circle_rounded,
                label: 'Sudah diambil di $shopName',
                next: delivery != null,
              ),
            if (delivery != null)
              TripStop(
                icon: Icons.location_on_rounded,
                active: !pickingUp,
                label: pickingUp ? 'Lalu antar ke $customer' : 'Pelanggan',
                location: delivery.destination,
              ),
            Gap.h8,
            Divider(color: context.colors.border, height: 1),
            Gap.h12,
            _Money(order),
            Gap.h16,
            if (pickingUp)
              Row(
                children: [
                  Expanded(
                    child: AsyncButton(
                      label: 'Lepas',
                      variant: MButtonVariant.secondary,
                      action: () =>
                          ref.read(orderRepoProvider).releaseOrder(order.id),
                    ),
                  ),
                  Gap.w12,
                  Expanded(
                    flex: 2,
                    child: AsyncButton(
                      label: 'Sudah diambil',
                      action: () =>
                          ref.read(orderRepoProvider).markInTransit(order.id),
                    ),
                  ),
                ],
              )
            else ...[
              AsyncButton(
                label: 'Tandai Diantar',
                action: () =>
                    ref.read(orderRepoProvider).markDelivered(order.id),
              ),
              if (order.courierCut != null)
                TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: context.colors.inkLo,
                    textStyle: context.text.small,
                  ),
                  onPressed: contactAdmin,
                  child: const Text(
                    'Pelanggan tidak membayar? Hubungi admin',
                    textAlign: TextAlign.center,
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

/// What the customer pays, and what of it is for the kurir.
class _Money extends StatelessWidget {
  const _Money(this.order);
  final OrderApp order;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.end,
    children: [
      if (order.payment.method == PaymentMethod.cash) ...[
        Expanded(
          flex: 3,
          child: Figure(
            label: 'Tagih, tunai atau transfer',
            value: order.totalAmount.formatBalance(),
            size: 24,
          ),
        ),
        Gap.w12,
      ],
      Expanded(
        flex: 2,
        child: Figure(
          label: 'Ongkir',
          value: order.deliveryFee.formatBalance(),
        ),
      ),
    ],
  );
}

class _Today extends StatelessWidget {
  const _Today({required this.delivered, required this.rating});

  final List<OrderApp> delivered;
  final double rating;

  @override
  Widget build(BuildContext context) {
    final divider = VerticalDivider(
      color: context.colors.border,
      width: BaseSize.w24,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Hari ini', style: context.text.h3),
        Gap.h12,
        MCard(
          padding: EdgeInsets.all(BaseSize.w16),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  flex: 5,
                  child: Figure(
                    label: 'Pendapatan',
                    value: earningsOf(delivered).formatBalance(),
                  ),
                ),
                divider,
                Expanded(
                  flex: 3,
                  child: Figure(label: 'Sampai', value: '${delivered.length}'),
                ),
                if (rating > 0) ...[
                  divider,
                  Expanded(
                    flex: 3,
                    child: Figure(
                      label: 'Rating',
                      value: rating.toStringAsFixed(1),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
