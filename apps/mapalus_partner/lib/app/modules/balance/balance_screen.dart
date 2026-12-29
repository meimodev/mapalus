import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_partner/app/modules/balance/balance_controller.dart';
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
                  Gap.h8,
                  Text(
                    kurir
                        ? 'Saat kamu mengambil pesanan, saldo dipotong sebesar '
                              'tagihan pelanggan dikurangi ongkir. Pelanggan lalu '
                              'membayar kamu saat pesanan tiba.\n\n'
                              'Untuk isi saldo, transfer Rp 50.000 sampai '
                              'Rp 1.000.000 lalu kirim buktinya lewat WhatsApp. '
                              'Admin juga bisa mentransfer kembali saldo yang tidak '
                              'dipakai.'
                        : 'Harga produk masuk ke saldo saat kurir mengambil '
                              'pesanan, dikurangi komisi Mapalus. Saldo ditransfer '
                              'ke rekening toko setiap Senin, mulai Rp 50.000. '
                              'Di bawah itu, ikut minggu berikutnya.',
                    style: context.text.small.copyWith(
                      color: context.colors.inkLo,
                    ),
                  ),
                  Gap.h16,
                  MButton(
                    label: kurir ? 'Isi saldo lewat WhatsApp' : 'Hubungi admin',
                    variant: kurir
                        ? MButtonVariant.primary
                        : MButtonVariant.secondary,
                    full: true,
                    onPressed: contactAdmin,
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
                    _EntryRow(entry: entry),
                  if (balance.entries.more) const MLoadMore(balanceList),
                ],
              ),
            ),
      ),
    );
  }
}

class _EntryRow extends StatelessWidget {
  const _EntryRow({required this.entry});
  final BalanceEntry entry;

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
