import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

import '../../shared/admin_theme.dart';
import '../../shared/admin_widgets.dart';
import '../../shared/list_window.dart';
import 'balances_screen.dart' show AskDialog;

/// What an admin still has to check, the oldest first. Also on the dashboard, and counted in the side rail.
final openTopUpsProvider = StreamProvider.autoDispose<List<TopUp>>(
  (ref) => ref
      .watch(balanceRepoProvider)
      .watchTopUps(statuses: const [TopUpStatus.pending])
      .map((rows) => rows.reversed.toList()),
);

const _settledList = 'top-ups';

final _settledProvider = StreamProvider.autoDispose<ListPage<TopUp>>((ref) {
  final window = ref.watch(listWindowProvider(_settledList));
  return ref
      .watch(balanceRepoProvider)
      .watchTopUps(
        statuses: const [TopUpStatus.confirmed, TopUpStatus.rejected],
        limit: window.rows + 1,
      )
      .map((rows) => pageOf(rows, window));
});

/// By request and not only by owner, whose next request has another photo.
final _proofProvider = FutureProvider.autoDispose
    .family<Uint8List?, ({String id, BalanceOwner owner})>(
      (ref, topUp) => ref.watch(balanceRepoProvider).topUpProof(topUp.owner),
    );

/// Isi saldo — couriers and shops who have transferred money to Mapalus (ADR-0020). The bank account decides, not the photo.
class TopUpsScreen extends ConsumerWidget {
  const TopUpsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final open = ref.watch(openTopUpsProvider);
    final settled = ref.watch(_settledProvider);
    return open.when(
      skipError: true, // keep what we have while it retries
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => AdminEmptyState(
        icon: Icons.error_outline,
        title: 'Gagal memuat isi saldo',
        subtitle: AppException.messageOf(e),
      ),
      data: (open) {
        final page = settled.value;
        return ListView(
          padding: const EdgeInsets.all(AdminSpace.x6),
          children: [
            Text(
              'Cocokkan dengan mutasi rekening Mapalus, bukan hanya dengan foto. '
              'Konfirmasi hanya jika uangnya sudah masuk dan jumlahnya sama. Kurir '
              'atau toko langsung diberi tahu di aplikasinya.',
              style: context.adminText.body,
            ),
            const SizedBox(height: AdminSpace.x4),
            if (open.isEmpty)
              AdminCard(
                child: Text(
                  'Tidak ada isi saldo yang perlu dicek.',
                  style: context.adminText.body,
                ),
              ),
            for (final topUp in open) ...[
              _OpenCard(topUp, key: ValueKey(topUp.id)),
              const SizedBox(height: AdminSpace.x4),
            ],
            const SizedBox(height: AdminSpace.x5),
            Text('Selesai', style: context.adminText.h2),
            const SizedBox(height: AdminSpace.x3),
            if (page == null)
              Text(
                settled.hasError
                    ? AppException.messageOf(settled.error!)
                    : 'Memuat…',
                style: context.adminText.small,
              )
            else if (page.rows.isEmpty)
              Text(
                'Belum ada isi saldo yang selesai.',
                style: context.adminText.small,
              )
            else
              AdminCard(
                padding: const EdgeInsets.symmetric(horizontal: AdminSpace.x5),
                child: Column(
                  children: [
                    for (final (i, topUp) in page.rows.indexed) ...[
                      if (i > 0)
                        Divider(height: 1, color: context.colors.border),
                      SettledRow(
                        name: topUp.name,
                        details: [
                          if (topUp.settledAt case final at?)
                            at.toStringFormatted('dd/MM/yyyy HH:mm'),
                          if (topUp.reason.isNotEmpty) topUp.reason,
                        ].join(' · '),
                        success: topUp.status == TopUpStatus.confirmed
                            ? 'Masuk saldo'
                            : null,
                        amount: topUp.amount.formatBalance(),
                      ),
                    ],
                    if (page.more)
                      LoadMoreButton(_settledList, loading: settled.isLoading),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

class _OpenCard extends ConsumerWidget {
  const _OpenCard(this.topUp, {super.key});
  final TopUp topUp;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final TopUp(:id, :driverId, :partnerId, :name, :phone, :createdAt) = topUp;
    final amount = topUp.amount.formatBalance();
    final proof = _proofProvider((
      id: id,
      owner: (driverId: driverId, partnerId: partnerId),
    ));
    void open(Widget dialog) =>
        showDialog<void>(context: context, builder: (_) => dialog);

    return AdminCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AdminStatusBadge(
                  label: 'Perlu dicek',
                  icon: Icons.schedule,
                  color: context.colors.warning,
                  soft: context.colors.warningSoft,
                ),
                const SizedBox(height: AdminSpace.x2),
                SelectableText(
                  amount,
                  style: context.adminText.h1.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: AdminSpace.x3),
                Text(name, style: context.adminText.bodyStrong),
                Text(
                  partnerId == null ? 'Kurir' : 'Toko',
                  style: context.adminText.small,
                ),
                if (phone.isNotEmpty)
                  SelectableText(phone, style: context.adminText.body),
                if (driverId != null)
                  SelectableText(
                    'ID $driverId',
                    style: context.adminText.small,
                  ),
                Text(
                  'Diminta ${createdAt.toStringFormatted('dd/MM/yyyy HH:mm')}',
                  style: context.adminText.small,
                ),
                const SizedBox(height: AdminSpace.x5),
                Wrap(
                  spacing: AdminSpace.x3,
                  runSpacing: AdminSpace.x3,
                  children: [
                    AdminButton(
                      label: 'Konfirmasi',
                      onPressed: () => open(
                        AskDialog(
                          title: 'Konfirmasi isi saldo · $name',
                          text:
                              'Konfirmasi hanya setelah $amount terlihat di rekening '
                              'Mapalus. Saldo $name langsung bertambah.',
                          label: 'Nomor referensi bank',
                          confirm: 'Tambah $amount',
                          onConfirm: (reference) => ref
                              .read(balanceRepoProvider)
                              .confirmTopUp(topUp, reference: reference),
                        ),
                      ),
                    ),
                    AdminButton(
                      label: 'Tolak',
                      variant: AdminButtonVariant.danger,
                      onPressed: () => open(
                        AskDialog(
                          title: 'Tolak isi saldo · $name',
                          text:
                              'Saldo tidak bertambah. Jika jumlahnya salah, tulis '
                              'jumlah yang masuk agar $name bisa mengirim ulang.',
                          label: 'Alasan (terlihat oleh $name)',
                          confirm: 'Tolak isi saldo',
                          onConfirm: (reason) => ref
                              .read(balanceRepoProvider)
                              .rejectTopUp(topUp, reason: reason),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: AdminSpace.x5),
          PrivatePhoto(
            label: 'Bukti transfer',
            photo: ref.watch(proof),
            onRetry: () => ref.invalidate(proof),
          ),
        ],
      ),
    );
  }
}
