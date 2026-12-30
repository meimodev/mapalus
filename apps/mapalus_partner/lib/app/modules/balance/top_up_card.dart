import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_partner/app/modules/balance/balance_controller.dart';
import 'package:mapalus_partner/app/modules/balance/request_card.dart';

/// On the dashboard: how the top-up ended.
class TopUpNotice extends ConsumerWidget {
  const TopUpNotice({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final topUp = ref.watch(currentTopUpProvider);
    if (topUp == null || topUp.status == TopUpStatus.pending) {
      return const SizedBox.shrink();
    }
    final confirmed = topUp.status == TopUpStatus.confirmed;
    final amount = topUp.amount.formatBalance();
    return RequestNotice(
      success: confirmed,
      title: confirmed ? '$amount masuk ke saldo' : 'Isi saldo $amount ditolak',
      message: confirmed
          ? 'Isi saldo sudah dikonfirmasi admin.'
          : 'Alasan: ${topUp.reason}',
      onSeen: () => ref.read(balanceRepoProvider).markTopUpSeen(topUp.id),
    );
  }
}

/// Under the balance: the top-up while it waits, and how it ended.
class TopUpCard extends ConsumerWidget {
  const TopUpCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final topUp = ref.watch(currentTopUpProvider);
    if (topUp == null) return const SizedBox.shrink();
    return RequestCard(
      status: switch (topUp.status) {
        TopUpStatus.pending => (
          'Isi saldo sedang dicek',
          MBadgeTone.warning,
          Icons.schedule_rounded,
        ),
        TopUpStatus.confirmed => (
          'Isi saldo berhasil',
          MBadgeTone.success,
          Icons.check_circle_rounded,
        ),
        TopUpStatus.rejected => (
          'Isi saldo ditolak',
          MBadgeTone.danger,
          Icons.cancel_rounded,
        ),
      },
      at: topUp.settledAt ?? topUp.createdAt,
      amount: topUp.amount,
      note: switch (topUp.status) {
        TopUpStatus.pending =>
          'Admin sedang mencocokkan transfermu. Saldo bertambah setelah '
              'dikonfirmasi.',
        TopUpStatus.confirmed => 'Sudah masuk ke saldo kamu.',
        TopUpStatus.rejected => 'Tidak masuk ke saldo. Alasan: ${topUp.reason}',
      },
      onSeen: topUp.status == TopUpStatus.pending
          ? null
          : () => ref.read(balanceRepoProvider).markTopUpSeen(topUp.id),
    );
  }
}
