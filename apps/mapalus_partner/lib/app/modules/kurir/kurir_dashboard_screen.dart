import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_partner/app/modules/balance/balance.dart';
import 'package:mapalus_partner/app/modules/kurir/kurir_controller.dart';
import 'package:mapalus_partner/app/widgets/widgets.dart';

/// Kurir (delivery driver) dashboard. Distinct from the intercity
/// `DriverDashboardScreen`. Gated on an approved Driver record; otherwise shows
/// the verification state. See CONTEXT.md "Pengantaran lewat kurir".
class KurirDashboardScreen extends ConsumerWidget {
  const KurirDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final driverAsync = ref.watch(currentDriverProvider);

    return ScreenWrapper(
      padding: EdgeInsets.symmetric(horizontal: BaseSize.w16),
      // The mode-escape gear sits OUTSIDE `when` so it renders in every state —
      // loading, error, not-registered, and pending-verification — never letting
      // a kurir get stranded with no way back to the mode-gate.
      // CONTEXT.md "Ganti layanan (mode escape)".
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Gap.h16,
          const Align(
            alignment: Alignment.centerRight,
            child: SettingsGearButton(),
          ),
          Expanded(
            child: driverAsync.when(
              skipError: true, // keep what we have while it retries
              loading: () => const Center(child: MLoading()),
              error: (e, _) => Center(
                child: MEmptyState(
                  icon: Icons.cloud_off_rounded,
                  title: 'Gagal memuat',
                  subtitle: AppException.messageOf(e),
                ),
              ),
              data: (driver) {
                if (driver == null) {
                  return _NotRegistered(
                    onRegister: () => context.pushNamed('kurir-onboarding'),
                  );
                }
                if (!driver.status.canClaim) {
                  return _AwaitingVerification(driver: driver);
                }
                return _ApprovedDashboard(driver: driver);
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _NotRegistered extends StatelessWidget {
  const _NotRegistered({required this.onRegister});
  final VoidCallback onRegister;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: MEmptyState(
        icon: Icons.local_shipping_outlined,
        title: 'Daftar sebagai kurir',
        subtitle:
            'Kamu belum terdaftar sebagai kurir. Daftar dulu untuk mulai '
            'mengambil pesanan.',
        actionLabel: 'Daftar kurir',
        onAction: onRegister,
      ),
    );
  }
}

class _AwaitingVerification extends StatelessWidget {
  const _AwaitingVerification({required this.driver});
  final Driver driver;

  @override
  Widget build(BuildContext context) {
    if (driver.status == DriverStatus.suspended) {
      return const Center(
        child: MEmptyState(
          icon: Icons.block_rounded,
          title: 'Akun kurir ditangguhkan',
          subtitle: 'Hubungi admin Mapalus untuk mengaktifkannya kembali.',
          actionLabel: 'Hubungi admin',
          onAction: contactAdmin,
        ),
      );
    }
    return const Center(
      child: MEmptyState(
        icon: Icons.hourglass_top_rounded,
        title: 'Menunggu verifikasi',
        subtitle:
            'Akun kurir kamu sedang ditinjau admin. Kamu bisa mengambil '
            'pesanan setelah disetujui.',
      ),
    );
  }
}

class _ApprovedDashboard extends ConsumerWidget {
  const _ApprovedDashboard({required this.driver});
  final Driver driver;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ordersAsync = ref.watch(kurirOrdersProvider);
    final myOrders = ordersAsync.value ?? const [];
    final poolAsync = ref.watch(kurirPoolProvider);
    final pool = poolAsync.value ?? const [];

    final active = myOrders
        .where(
          (o) =>
              o.status == OrderStatus.claimed ||
              o.status == OrderStatus.inTransit,
        )
        .toList();
    final done = myOrders.where(
      (o) =>
          o.status == OrderStatus.delivered || o.status == OrderStatus.finished,
    );
    final earnings = done.fold<double>(0, (acc, o) => acc + o.deliveryFee);

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Gap.h16,
          Text(
            'Halo, ${driver.name}',
            style: context.text.small.copyWith(color: context.colors.inkLo),
          ),
          Gap.h4,
          Text('Dashboard kurir', style: context.text.displayMd),
          Gap.h16,
          const BalanceCard(),
          _EarningsCard(amount: earnings, completed: done.length),
          Gap.h16,
          Text('Trip aktif', style: context.text.bodyStrong),
          Gap.h8,
          if (active.isEmpty)
            Text(
              _emptyText(ordersAsync, 'Belum ada trip aktif.'),
              style: context.text.small.copyWith(color: context.colors.inkLo),
            )
          else
            ...active.map(
              (o) => Padding(
                padding: EdgeInsets.only(bottom: BaseSize.h12),
                child: _ActiveCard(order: o),
              ),
            ),
          Gap.h24,
          Text('Pesanan tersedia', style: context.text.bodyStrong),
          Gap.h8,
          if (pool.isEmpty)
            Text(
              _emptyText(poolAsync, 'Belum ada pesanan di antrean.'),
              style: context.text.small.copyWith(color: context.colors.inkLo),
            )
          else
            ...pool.map(
              (o) => Padding(
                padding: EdgeInsets.only(bottom: BaseSize.h12),
                child: _PoolCard(order: o),
              ),
            ),
          Gap.h24,
        ],
      ),
    );
  }

  /// An empty list may also mean "not loaded yet" or "could not load".
  String _emptyText(AsyncValue<List<Object>> orders, String none) =>
      switch (orders) {
        AsyncValue(hasValue: true) => none,
        AsyncValue(:final error?) => AppException.messageOf(error),
        _ => 'Memuat…',
      };
}

class _EarningsCard extends StatelessWidget {
  const _EarningsCard({required this.amount, required this.completed});
  final double amount;
  final int completed;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(BaseSize.w16),
      decoration: BoxDecoration(
        color: context.colors.surface,
        gradient: context.colors.fade(
          context.colors.surface,
          context.colors.surfaceHi,
        ),
        borderRadius: BorderRadius.circular(BaseSize.radiusLg),
        border: Border.all(color: context.colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'PENDAPATAN',
            style: context.text.overline.copyWith(color: context.colors.inkLo),
          ),
          Gap.h8,
          Text(
            amount.formatNumberToCurrency(),
            style: context.text.displayMd.tabular,
          ),
          Gap.h12,
          Text(
            '$completed pengantaran selesai',
            style: context.text.small.copyWith(color: context.colors.inkLo),
          ),
        ],
      ),
    );
  }
}

class _PoolCard extends ConsumerWidget {
  const _PoolCard({required this.order});
  final PoolOrder order;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final balance = ref.watch(myBalanceProvider).value;
    // Not known yet: let them try, the database refuses it if the balance is too low.
    final short = balance == null ? 0 : order.amount - balance.amount;
    return MCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            order.partnerName.isEmpty ? 'Pesanan' : order.partnerName,
            style: context.text.h3,
          ),
          Gap.h4,
          Text(
            [
              'Ongkir ${order.deliveryFee.formatNumberToCurrency()}',
              if (order.amount > 0)
                'Dipotong dari saldo ${order.amount.formatNumberToCurrency()}',
            ].join('\n'),
            style: context.text.small.copyWith(color: context.colors.inkLo),
          ),
          Gap.h12,
          if (order.amount > 0 && short > 0) ...[
            Text(
              'Saldo kurang ${short.formatNumberToCurrency()}',
              style: context.text.bodyStrong.copyWith(
                color: context.colors.danger,
              ),
            ),
            Gap.h8,
            MButton(
              label: 'Isi saldo',
              variant: MButtonVariant.secondary,
              full: true,
              onPressed: () => context.pushNamed('balance'),
            ),
          ] else
            AsyncButton(
              label: 'Ambil',
              action: () async {
                final messenger = ScaffoldMessenger.of(context);
                if (await ref.read(orderRepoProvider).claimOrder(order.id)) {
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

class _ActiveCard extends ConsumerWidget {
  const _ActiveCard({required this.order});
  final OrderApp order;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isClaimed = order.status == OrderStatus.claimed;
    final shop = isClaimed
        ? ref.watch(kurirShopProvider(order.partnerId)).value?.location
        : null;

    return MCard(
      background: context.colors.brandTile,
      borderColor: context.colors.brand,
      // Customer, address and items.
      onTap: () => context.pushNamed('order-detail', extra: order.id),
      child: OnBrandTile(
        builder: (context) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              order.status.translate,
              style: context.text.small.copyWith(
                color: context.colors.brandInk,
              ),
            ),
            Text(
              order.partnerName.isEmpty ? 'Pesanan' : order.partnerName,
              style: context.text.h3,
            ),
            Gap.h4,
            Text(
              [
                if (shop != null) 'Ambil di ${shop.place}',
                if (order.delivery case final delivery?)
                  [
                    'Antar ke ${delivery.destination.place}',
                    if (delivery.destination.detail.isNotEmpty)
                      delivery.destination.detail,
                  ].join(' · '),
                if (order.payment.method == PaymentMethod.cash)
                  'Tagih ${order.totalAmount.formatNumberToCurrency()} (tunai atau transfer)',
                'Ongkir ${order.deliveryFee.formatNumberToCurrency()}',
              ].join('\n'),
              style: context.text.small.copyWith(color: context.colors.inkLo),
            ),
            Gap.h8,
            Row(
              children: [
                Text(
                  'Lihat alamat & peta',
                  style: context.text.small.copyWith(
                    color: context.colors.brandInk,
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: context.colors.brand,
                ),
              ],
            ),
            Gap.h12,
            if (isClaimed)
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
                  SizedBox(width: 12.w),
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
                Center(
                  child: TextButton(
                    style: TextButton.styleFrom(
                      foregroundColor: context.colors.brandInk,
                    ),
                    onPressed: contactAdmin,
                    child: const Text(
                      'Pelanggan tidak membayar? Hubungi admin',
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
