import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_partner/app/modules/kurir/kurir_controller.dart';
import 'package:mapalus_partner/app/widgets/settings_gear_button.dart';

/// Kurir (delivery driver) dashboard. Distinct from the intercity
/// `DriverDashboardScreen`. Gated on an approved Driver record; otherwise shows
/// the verification state. See CONTEXT.md "Pengantaran lewat kurir".
class KurirDashboardScreen extends ConsumerWidget {
  const KurirDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Approved kurir subscribe to the pool-broadcast topic; pending/none leave
    // it. Matches the Cloud Function's KURIR_TOPIC (CONTEXT.md "Notifikasi
    // kurir").
    ref.listen(currentDriverProvider, (_, next) {
      final driver = next.value;
      final fm = FirebaseMessaging.instance;
      if (driver != null && driver.status.canClaim) {
        fm.subscribeToTopic('kurir');
      } else {
        fm.unsubscribeFromTopic('kurir');
      }
    });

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
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Gagal memuat: $e')),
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
    final myOrders = ref.watch(kurirOrdersProvider).value ?? const [];
    final pool = ref.watch(kurirPoolProvider).value ?? const [];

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
            style: BaseTypography.small.copyWith(color: BaseColor.inkLo),
          ),
          Gap.h4,
          Text('Dashboard kurir', style: BaseTypography.displayMd),
          Gap.h16,
          _EarningsCard(amount: earnings, completed: done.length),
          Gap.h16,
          Text('Trip aktif', style: BaseTypography.bodyStrong),
          Gap.h8,
          if (active.isEmpty)
            Text(
              'Belum ada trip aktif.',
              style: BaseTypography.small.copyWith(color: BaseColor.inkLo),
            )
          else
            ...active.map(
              (o) => Padding(
                padding: EdgeInsets.only(bottom: BaseSize.h12),
                child: _ActiveCard(order: o),
              ),
            ),
          Gap.h24,
          Text('Pesanan tersedia', style: BaseTypography.bodyStrong),
          Gap.h8,
          if (pool.isEmpty)
            Text(
              'Belum ada pesanan di antrean.',
              style: BaseTypography.small.copyWith(color: BaseColor.inkLo),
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
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [BaseColor.surface, BaseColor.surfaceHi],
        ),
        borderRadius: BorderRadius.circular(BaseSize.radiusLg),
        border: Border.all(color: BaseColor.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'PENDAPATAN',
            style: BaseTypography.overline.copyWith(color: BaseColor.inkLo),
          ),
          Gap.h8,
          Text(
            amount.formatNumberToCurrency(),
            style: BaseTypography.displayMd,
          ),
          Gap.h12,
          Text(
            '$completed pengantaran selesai',
            style: BaseTypography.small.copyWith(color: BaseColor.inkLo),
          ),
        ],
      ),
    );
  }
}

class _PoolCard extends ConsumerWidget {
  const _PoolCard({required this.order});
  final OrderApp order;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            order.partnerName.isEmpty ? 'Pesanan' : order.partnerName,
            style: BaseTypography.h3,
          ),
          Gap.h4,
          Text(
            'Ongkir ${order.deliveryFee.formatNumberToCurrency()}',
            style: BaseTypography.small.copyWith(color: BaseColor.inkLo),
          ),
          Gap.h12,
          MButton(
            label: 'Ambil',
            full: true,
            onPressed: () async {
              final ok = await ref
                  .read(kurirActionsProvider.notifier)
                  .claim(order);
              if (!context.mounted) return;
              if (!ok) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Pesanan sudah diambil kurir lain.'),
                  ),
                );
              }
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
    final notifier = ref.read(kurirActionsProvider.notifier);
    final isClaimed = order.status == OrderStatus.claimed;

    return MCard(
      background: BaseColor.brandSoft,
      borderColor: BaseColor.brand,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                order.partnerName.isEmpty ? 'Pesanan' : order.partnerName,
                style: BaseTypography.h3,
              ),
              Text(
                order.status.translate,
                style: BaseTypography.small.copyWith(color: BaseColor.brand),
              ),
            ],
          ),
          Gap.h4,
          Text(
            'Ongkir ${order.deliveryFee.formatNumberToCurrency()}',
            style: BaseTypography.small.copyWith(color: BaseColor.inkLo),
          ),
          Gap.h12,
          if (isClaimed)
            Row(
              children: [
                Expanded(
                  child: MButton(
                    label: 'Lepas',
                    variant: MButtonVariant.secondary,
                    full: true,
                    onPressed: () => notifier.release(order),
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  flex: 2,
                  child: MButton(
                    label: 'Sudah diambil',
                    full: true,
                    onPressed: () => notifier.markInTransit(order),
                  ),
                ),
              ],
            )
          else
            MButton(
              label: 'Tandai Diantar',
              full: true,
              onPressed: () => notifier.markDelivered(order),
            ),
        ],
      ),
    );
  }
}
