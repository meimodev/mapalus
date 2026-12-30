import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_partner/app/modules/balance/balance_controller.dart';
import 'package:mapalus_partner/app/modules/balance/copy_line.dart';
import 'package:mapalus_partner/app/modules/balance/top_up_card.dart';
import 'package:mapalus_partner/app/modules/balance/top_up_sheet.dart';
import 'package:mapalus_partner/app/modules/balance/withdraw_sheet.dart';
import 'package:mapalus_partner/app/modules/balance/withdrawal_card.dart';
import 'package:mapalus_partner/app/modules/mode_gate/mode_gate_screen.dart';

/// The balance on a dashboard; a tap opens [BalanceScreen]. Hidden until Mapalus uses balances.
class BalanceCard extends ConsumerWidget {
  const BalanceCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final balance = ref.watch(myBalanceProvider).value;
    if (balance == null || !ref.watch(balanceInUseProvider)) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: EdgeInsets.only(bottom: BaseSize.h16),
      child: MCard(
        onTap: () => context.pushNamed('balance'),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'SALDO',
                    style: context.text.overline.copyWith(
                      color: context.colors.inkLo,
                    ),
                  ),
                  Gap.h4,
                  Text(
                    balance.amount.formatBalance(),
                    style: context.text.displayMd.tabular.copyWith(
                      fontSize: 20.sp,
                      height: 26 / 20,
                      letterSpacing: 0,
                      color: balance.amount < 0 ? context.colors.danger : null,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: context.colors.inkLo),
          ],
        ),
      ),
    );
  }
}

/// The balance, how money gets in or out, and what changed it.
class BalanceScreen extends ConsumerWidget {
  const BalanceScreen({super.key, this.asTab = false});

  /// Under the bottom tabs of a kurir: a title like the other tabs, and no way back.
  final bool asTab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kurir = ref.watch(partnerModeProvider) == PartnerMode.kurir;
    final withdrawals =
        ref.watch(myWithdrawalsProvider).value ?? const <Withdrawal>[];
    final open = withdrawals.any((w) => w.status.isOpen);
    final amount = ref.watch(myBalanceProvider).value?.amount ?? 0;
    final driverId = ref.watch(balanceOwnerProvider)?.driverId;
    final waiting =
        ref.watch(currentTopUpProvider)?.status == TopUpStatus.pending;
    const howToTopUp =
        'Untuk isi saldo, transfer Rp 50.000 sampai Rp 1.000.000 ke rekening '
        'Mapalus lalu kirim buktinya. Saldo bertambah setelah admin '
        'mengonfirmasi.';
    final withdraw = MButton(
      label: 'Tarik saldo',
      variant: kurir ? MButtonVariant.secondary : MButtonVariant.primary,
      full: true,
      // One at a time: the card above tells about the one that is not finished.
      onPressed: open || amount <= 0
          ? null
          : () => showMSheet<void>(
              context: context,
              builder: (_) => const WithdrawSheet(),
            ),
    );
    final topUp = MButton(
      label: 'Isi saldo',
      variant: kurir ? MButtonVariant.primary : MButtonVariant.secondary,
      full: true,
      // One at a time, as with a withdrawal.
      onPressed: waiting
          ? null
          : () {
              // The account to transfer to may have changed.
              ref.invalidate(balanceSettingsProvider);
              showMSheet<void>(
                context: context,
                builder: (_) => const TopUpSheet(),
              );
            },
    );
    return Scaffold(
      backgroundColor: context.colors.canvas,
      appBar: asTab ? null : const MAppBar(title: 'Saldo', center: true),
      body: SafeArea(
        child: ref
            .watch(myBalanceProvider)
            .when(
              // Keep what we have while more is on its way, or while it retries.
              skipLoadingOnReload: true,
              skipError: true,
              loading: () => const Center(child: MLoading()),
              error: (e, _) => Center(
                child: MEmptyState(
                  icon: Icons.cloud_off_rounded,
                  title: 'Gagal memuat saldo',
                  subtitle: AppException.messageOf(e),
                ),
              ),
              data: (balance) => ListView(
                padding: EdgeInsets.symmetric(
                  horizontal: BaseSize.w20,
                  vertical: BaseSize.h16,
                ),
                children: [
                  if (asTab) ...[
                    Text('Saldo', style: context.text.displayMd),
                    Gap.h16,
                  ],
                  Text(
                    balance.amount.formatBalance(),
                    style: context.text.displayMd.tabular.copyWith(
                      color: balance.amount < 0 ? context.colors.danger : null,
                    ),
                  ),
                  // For the admin, who finds them by it.
                  if (driverId != null)
                    CopyLine(
                      driverId,
                      label: 'ID kurir ',
                      tooltip: 'Salin ID kurir',
                      style: context.text.small.copyWith(
                        color: context.colors.inkLo,
                      ),
                    ),
                  Gap.h16,
                  const TopUpCard(),
                  const WithdrawalCard(),
                  // A kurir mostly fills it, a shop mostly takes from it.
                  if (kurir) topUp else withdraw,
                  Gap.h12,
                  if (kurir) withdraw else topUp,
                  Gap.h16,
                  Text(
                    kurir
                        ? 'Saat kamu mengambil pesanan, saldo dipotong sebesar '
                              'tagihan pelanggan dikurangi ongkir. Pelanggan lalu '
                              'membayar kamu saat pesanan tiba.\n\n'
                              '$howToTopUp '
                              'Saldo yang tidak dipakai bisa kamu tarik ke '
                              'rekeningmu.'
                        : 'Harga produk masuk ke saldo saat kurir mengambil '
                              'pesanan, dikurangi komisi Mapalus. Saldo ditransfer '
                              'ke rekening toko setiap Senin, mulai Rp 50.000. '
                              'Di bawah itu, ikut minggu berikutnya. Perlu lebih '
                              'cepat? Tarik saldo kapan saja.\n\n'
                              'Saldo minus bisa kamu lunasi dengan isi saldo. '
                              '$howToTopUp',
                    style: context.text.small.copyWith(
                      color: context.colors.inkLo,
                    ),
                  ),
                  Gap.h24,
                  Text('Riwayat', style: context.text.bodyStrong),
                  Gap.h8,
                  if (balance.entries.rows.isEmpty)
                    Text(
                      'Belum ada riwayat.',
                      style: context.text.small.copyWith(
                        color: context.colors.inkLo,
                      ),
                    ),
                  for (final entry in balance.entries.rows)
                    _EntryRow(
                      entry: entry,
                      withdrawal: withdrawals
                          .where((w) => w.id == entry.reference)
                          .firstOrNull,
                    ),
                  if (balance.entries.more) const MLoadMore(balanceList),
                ],
              ),
            ),
      ),
    );
  }
}

class _EntryRow extends StatelessWidget {
  const _EntryRow({required this.entry, this.withdrawal});
  final BalanceEntry entry;

  /// The one this line belongs to.
  final Withdrawal? withdrawal;

  @override
  Widget build(BuildContext context) {
    return Container(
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
                Text(entry.kind.label, style: context.text.bodyMedium),
                Text(
                  [
                    entry.createdAt.EddMMMHHmm,
                    if (entry.orderNumber case final number?) '#$number',
                    if (entry.note.isNotEmpty) entry.note,
                    if (withdrawal case final w?)
                      switch (w.status) {
                        WithdrawalStatus.pending => 'Menunggu persetujuan',
                        WithdrawalStatus.approved => 'Menunggu transfer',
                        WithdrawalStatus.paid =>
                          'Sudah ditransfer, ref ${w.reference}',
                        WithdrawalStatus.rejected => 'Ditolak: ${w.reason}',
                      },
                  ].join(' · '),
                  style: context.text.small.copyWith(
                    color: context.colors.inkLo,
                  ),
                ),
              ],
            ),
          ),
          Gap.w12,
          Text(
            entry.amount.formatBalance(plus: true),
            style: context.text.bodyStrong.tabular.copyWith(
              color: entry.amount > 0
                  ? context.colors.success
                  : context.colors.inkHi,
            ),
          ),
        ],
      ),
    );
  }
}
