import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_partner/app/modules/balance/balance.dart';
import 'package:mapalus_partner/app/modules/kurir/kurir_controller.dart';
import 'package:mapalus_partner/app/modules/kurir/tabs/pool_card.dart';

/// The orders for later that no kurir has yet, and the balance that pays for them. "Antar sekarang"
/// rings instead, and waits on the Dashboard.
class QueueTab extends ConsumerWidget {
  const QueueTab({super.key, required this.onClaimed, required this.onTopUp});

  /// Goes to the trip.
  final VoidCallback onClaimed;

  /// Goes to the balance.
  final VoidCallback onTopUp;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final balance = ref.watch(balanceInUseProvider)
        ? ref.watch(myBalanceProvider).value
        : null;

    return ScreenWrapper(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 16.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Antrean', style: context.text.displayMd),
                if (balance != null)
                  Text(
                    'Saldo kamu ${balance.amount.formatBalance()}',
                    style: context.text.body.tabular.copyWith(
                      color: balance.amount < 0
                          ? context.colors.danger
                          : context.colors.inkLo,
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: ref
                .watch(kurirPoolProvider)
                .whenData((pool) => [...pool.where((o) => !o.isOnDemand)])
                .when(
                  skipError: true, // keep what we have while it retries
                  loading: () => const TabSkeleton(),
                  error: (e, _) => _Centered(
                    MEmptyState(
                      icon: Icons.cloud_off_rounded,
                      title: 'Gagal memuat antrean',
                      subtitle: AppException.messageOf(e),
                    ),
                  ),
                  data: (pool) => pool.isEmpty
                      ? const _Centered(
                          MEmptyState(
                            icon: Icons.move_to_inbox_rounded,
                            title: 'Belum ada pesanan terjadwal',
                            subtitle:
                                'Pesanan untuk diantar nanti muncul di sini begitu '
                                'toko menerimanya.',
                          ),
                        )
                      : ListView.separated(
                          padding: EdgeInsets.fromLTRB(20.w, 0, 20.w, 24.h),
                          itemCount: pool.length,
                          separatorBuilder: (_, _) => Gap.h12,
                          itemBuilder: (_, i) => PoolCard(
                            // A button at work stays with its order.
                            key: ValueKey(pool[i].id),
                            order: pool[i],
                            onClaimed: onClaimed,
                            onTopUp: onTopUp,
                          ),
                        ),
                ),
          ),
        ],
      ),
    );
  }
}

class _Centered extends StatelessWidget {
  const _Centered(this.child);
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      Center(child: SingleChildScrollView(child: child));
}

/// Cards on their way.
class TabSkeleton extends StatelessWidget {
  const TabSkeleton({super.key});

  @override
  Widget build(BuildContext context) => ListView.separated(
    padding: EdgeInsets.symmetric(horizontal: 20.w),
    itemCount: 3,
    separatorBuilder: (_, _) => Gap.h12,
    itemBuilder: (_, _) => const MSkeleton(height: 132, radius: 16),
  );
}
