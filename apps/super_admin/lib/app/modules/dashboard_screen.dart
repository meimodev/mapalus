import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

import '../../shared/admin_theme.dart';
import '../../shared/admin_widgets.dart';
import 'driver_approval_screen.dart' show pendingDriversProvider;

/// Ringkasan operasional — the operator's at-a-glance overview plus a "Perlu
/// tindakan" surface (see CONTEXT.md "Perlu tindakan"). Metrics are passive;
/// the action panel is the only place that asks the operator to *do* something.

/// Every shop: the numbers count them all.
final partnersProvider = StreamProvider.autoDispose<List<Partner>>(
  (ref) => ref.watch(partnerRepoProvider).watchPartners(),
);

/// Orders within a rolling window — enough to derive today's count, the active
/// count, and the stuck queue client-side without composite indexes.
final recentOrdersProvider = StreamProvider.autoDispose<List<OrderApp>>((ref) {
  final now = DateTime.now();
  return ref
      .watch(orderRepoProvider)
      .readOrdersStream(
        GetOrdersRequest(
          dateRange: DateTimeRange(
            start: now.subtract(const Duration(days: 2)),
            // Open-ended, for a console that stays open for days.
            end: now.add(const Duration(days: 365)),
          ),
        ),
      );
});

/// A `placed` order is stuck when the partner has neither accepted nor rejected
/// it 30 minutes on (CONTEXT.md "Order tersendat"). Fixed threshold, not a
/// setting.
const _stuckThreshold = Duration(minutes: 30);

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final partnersAsync = ref.watch(partnersProvider);
    final partners = partnersAsync.value ?? const <Partner>[];
    final pendingAsync = ref.watch(pendingDriversProvider);
    final pending = pendingAsync.value ?? const <Driver>[];
    final ordersAsync = ref.watch(recentOrdersProvider);
    final orders = ordersAsync.value ?? const <OrderApp>[];

    final error =
        partnersAsync.error ?? pendingAsync.error ?? ordersAsync.error;
    // A number that is not known yet must not read as zero.
    String known(AsyncValue<Object?> source, int count) =>
        source.hasValue ? '$count' : '—';

    final now = DateTime.now();
    final activePartners = partners.where((p) => p.isActive).length;
    final todayOrders = orders
        .where((o) => _isSameDay(o.createdAt.toLocal(), now))
        .length;
    final activeOrders = orders.where((o) => o.status.isActive).length;
    final stuck =
        orders
            .where(
              (o) =>
                  o.status == OrderStatus.placed &&
                  o.confirmedAt == null &&
                  now.difference(o.createdAt) > _stuckThreshold,
            )
            .toList()
          ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

    final partnerPhones = {for (final p in partners) p.id: p.phone};

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AdminSpace.x6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (error != null) ...[
            Text(
              AppException.messageOf(error),
              style: context.adminText.body.copyWith(
                color: context.colors.danger,
              ),
            ),
            const SizedBox(height: AdminSpace.x4),
          ],
          Wrap(
            spacing: AdminSpace.x4,
            runSpacing: AdminSpace.x4,
            children: [
              _StatCard(
                icon: Icons.storefront_outlined,
                label: 'Mitra aktif',
                value: known(partnersAsync, activePartners),
                hint: 'dari ${partners.length} total',
              ),
              _StatCard(
                icon: Icons.verified_user_outlined,
                label: 'Kurir menunggu',
                value: known(pendingAsync, pending.length),
                hint: 'perlu verifikasi',
                accent: pending.isNotEmpty,
              ),
              _StatCard(
                icon: Icons.receipt_long_outlined,
                label: 'Order hari ini',
                value: known(ordersAsync, todayOrders),
                hint: 'dibuat hari ini',
              ),
              _StatCard(
                icon: Icons.local_shipping_outlined,
                label: 'Order aktif',
                value: known(ordersAsync, activeOrders),
                hint: 'sedang berjalan',
              ),
            ],
          ),
          const SizedBox(height: AdminSpace.x6),
          Text('Perlu tindakan', style: context.adminText.h1),
          const SizedBox(height: AdminSpace.x4),
          _KurirQueueCard(pending: pending, loading: !pendingAsync.hasValue),
          const SizedBox(height: AdminSpace.x4),
          _StuckOrdersCard(
            stuck: stuck,
            loading: !ordersAsync.hasValue,
            partnerPhones: partnerPhones,
          ),
        ],
      ),
    );
  }
}

bool _isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

// ── Stat card ────────────────────────────────────────────────────────────────

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.hint,
    this.accent = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final String hint;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 240,
      child: AdminCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  icon,
                  size: 20,
                  color: accent ? context.colors.brand : context.colors.inkLo,
                ),
                const SizedBox(width: AdminSpace.x2),
                Expanded(child: Text(label, style: context.adminText.label)),
              ],
            ),
            const SizedBox(height: AdminSpace.x3),
            Text(
              value,
              style: context.adminText.h1.copyWith(
                color: accent ? context.colors.brandInk : context.colors.inkHi,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 2),
            Text(hint, style: context.adminText.small),
          ],
        ),
      ),
    );
  }
}

// ── Antrean kurir ────────────────────────────────────────────────────────────

class _KurirQueueCard extends StatelessWidget {
  const _KurirQueueCard({required this.pending, required this.loading});
  final List<Driver> pending;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return AdminCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.verified_user_outlined,
                size: 18,
                color: context.colors.inkLo,
              ),
              const SizedBox(width: AdminSpace.x2),
              Text(
                'Antrean verifikasi kurir',
                style: context.adminText.bodyStrong,
              ),
              const Spacer(),
              if (pending.isNotEmpty)
                AdminButton(
                  label: 'Tinjau (${pending.length})',
                  variant: AdminButtonVariant.secondary,
                  onPressed: () => context.go('/drivers'),
                ),
            ],
          ),
          const SizedBox(height: AdminSpace.x3),
          if (loading)
            Text('Memuat…', style: context.adminText.small)
          else if (pending.isEmpty)
            Text(
              'Tidak ada kurir menunggu verifikasi.',
              style: context.adminText.small,
            )
          else
            for (final d in pending.take(5))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AdminSpace.x1),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(d.name, style: context.adminText.body),
                    ),
                    Text(
                      d.phone,
                      style: context.adminText.small.copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

// ── Order tersendat (read-only) ──────────────────────────────────────────────

class _StuckOrdersCard extends StatelessWidget {
  const _StuckOrdersCard({
    required this.stuck,
    required this.loading,
    required this.partnerPhones,
  });

  final List<OrderApp> stuck;
  final bool loading;
  final Map<String, String> partnerPhones;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    return AdminCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.hourglass_bottom,
                size: 18,
                color: context.colors.inkLo,
              ),
              const SizedBox(width: AdminSpace.x2),
              Text('Order tersendat', style: context.adminText.bodyStrong),
              const SizedBox(width: AdminSpace.x2),
              Text(
                '(belum dikonfirmasi >30 mnt)',
                style: context.adminText.small,
              ),
            ],
          ),
          const SizedBox(height: AdminSpace.x3),
          if (loading)
            Text('Memuat…', style: context.adminText.small)
          else if (stuck.isEmpty)
            Text(
              'Tidak ada order tersendat. Semua pesanan ditangani tepat waktu.',
              style: context.adminText.small,
            )
          else
            for (final o in stuck)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AdminSpace.x2),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 4,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            o.partnerName.isEmpty ? 'Mitra' : o.partnerName,
                            style: context.adminText.bodyStrong,
                          ),
                          Text(
                            'Konsumen: ${o.orderBy.name}',
                            style: context.adminText.small,
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      flex: 3,
                      child: Text(
                        'Telp mitra: ${_phoneFor(o)}',
                        style: context.adminText.small.copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 120,
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: AdminStatusBadge(
                          label: '${now.difference(o.createdAt).inMinutes} mnt',
                          icon: Icons.schedule,
                          color: context.colors.warning,
                          soft: context.colors.warningSoft,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }

  String _phoneFor(OrderApp o) {
    final p = partnerPhones[o.partnerId];
    return (p == null || p.isEmpty) ? '—' : p;
  }
}
