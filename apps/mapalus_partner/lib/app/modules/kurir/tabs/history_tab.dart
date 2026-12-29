import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_partner/app/modules/home/orders/orders_controller.dart';
import 'package:mapalus_partner/app/modules/kurir/kurir_controller.dart';
import 'package:mapalus_partner/app/modules/kurir/tabs/queue_tab.dart';

/// Every trip that is over, by day, with what it earned.
class HistoryTab extends ConsumerWidget {
  const HistoryTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ScreenWrapper(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 16.h),
            child: Text('Riwayat', style: context.text.displayMd),
          ),
          Expanded(
            child: ref
                .watch(kurirHistoryProvider)
                .when(
                  // Keep what we have while more is on its way, or while it retries.
                  skipLoadingOnReload: true,
                  skipError: true,
                  loading: () => const TabSkeleton(),
                  error: (e, _) => Center(
                    child: SingleChildScrollView(
                      child: MEmptyState(
                        icon: Icons.cloud_off_rounded,
                        title: 'Gagal memuat riwayat',
                        subtitle: AppException.messageOf(e),
                      ),
                    ),
                  ),
                  data: (loaded) =>
                      _buildDays(loaded.history, more: loaded.more),
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildDays(CourierHistory history, {required bool more}) {
    final days = tripsByDay(history.trips);
    if (days.isEmpty) {
      return const Center(
        child: SingleChildScrollView(
          child: MEmptyState(
            icon: Icons.history_rounded,
            title: 'Belum ada riwayat',
            subtitle: 'Pesanan yang sudah kamu antar muncul di sini.',
          ),
        ),
      );
    }
    return ListView.builder(
      padding: EdgeInsets.fromLTRB(20.w, 0, 20.w, 24.h),
      itemCount: 1 + days.length + (more ? 1 : 0),
      itemBuilder: (_, i) {
        if (i == 0) return _Total(history);
        if (i > days.length) return const MLoadMore(kurirHistoryList);
        final (:day, :trips) = days[i - 1];
        return _Day(day: day, trips: trips, earned: history.days[day] ?? 0);
      },
    );
  }
}

class _Total extends StatelessWidget {
  const _Total(this.history);
  final CourierHistory history;

  @override
  Widget build(BuildContext context) {
    final quiet = context.text.small.copyWith(color: context.colors.inkLo);
    return MCard(
      padding: EdgeInsets.all(BaseSize.w16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Total pendapatan', style: quiet),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              history.earned.formatBalance(),
              style: context.text.displayMd.tabular,
            ),
          ),
          Gap.h4,
          Text('${history.delivered} pengantaran sampai', style: quiet),
        ],
      ),
    );
  }
}

class _Day extends StatelessWidget {
  const _Day({required this.day, required this.trips, required this.earned});

  final DateTime day;
  final List<OrderApp> trips;

  /// Of the whole day, which may have trips that are not loaded yet.
  final double earned;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Gap.h24,
      Row(
        children: [
          Expanded(
            child: Text(
              isToday(day) ? 'Hari ini' : day.EEEEddMMM,
              style: context.text.h3,
            ),
          ),
          Gap.w12,
          Text(earned.formatBalance(), style: context.text.bodyStrong.tabular),
        ],
      ),
      Gap.h4,
      for (final trip in trips) _TripRow(trip),
    ],
  );
}

class _TripRow extends StatelessWidget {
  const _TripRow(this.order);
  final OrderApp order;

  @override
  Widget build(BuildContext context) {
    final quiet = context.text.small.copyWith(color: context.colors.inkLo);
    return InkWell(
      onTap: () => context.pushNamed('order-detail', extra: order.id),
      child: Container(
        padding: EdgeInsets.symmetric(vertical: BaseSize.h12),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: context.colors.border)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    order.partnerName.isEmpty ? 'Pesanan' : order.partnerName,
                    style: context.text.bodyMedium,
                  ),
                  Text(
                    [
                      deliveredTime(order).toLocal().HHmm,
                      '#${order.number}',
                      if (order.cancelReason.isNotEmpty) order.cancelReason,
                    ].join(' · '),
                    style: quiet,
                  ),
                ],
              ),
            ),
            Gap.w12,
            // A canceled trip is settled through the balance, not here.
            isDelivered(order)
                ? Text(
                    order.deliveryFee.formatBalance(),
                    style: context.text.bodyMedium.tabular,
                  )
                : Text(order.status.translate, style: quiet),
          ],
        ),
      ),
    );
  }
}
