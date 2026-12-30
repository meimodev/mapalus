import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_partner/app/modules/balance/balance_controller.dart';
import 'package:mapalus_partner/app/modules/balance/request_card.dart';

/// On the dashboard: how the withdrawal ended.
class WithdrawalNotice extends ConsumerWidget {
  const WithdrawalNotice({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final withdrawal = ref.watch(currentWithdrawalProvider);
    if (withdrawal == null || withdrawal.status.isOpen) {
      return const SizedBox.shrink();
    }
    final paid = withdrawal.status == WithdrawalStatus.paid;
    final amount = withdrawal.amount.formatBalance();
    return RequestNotice(
      success: paid,
      title: paid ? '$amount sudah ditransfer' : 'Penarikan $amount ditolak',
      message: paid
          ? '${withdrawal.bank} ${withdrawal.accountNumber}'
          : 'Uangnya kembali ke saldo. Alasan: ${withdrawal.reason}',
      onSeen: () =>
          ref.read(balanceRepoProvider).markWithdrawalSeen(withdrawal.id),
    );
  }
}

/// Under the balance: the withdrawal while it waits, and how it ended.
class WithdrawalCard extends ConsumerWidget {
  const WithdrawalCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final withdrawal = ref.watch(currentWithdrawalProvider);
    if (withdrawal == null) return const SizedBox.shrink();
    final Withdrawal(:status, :bank, :accountNumber, :accountOwner) =
        withdrawal;
    return RequestCard(
      status: switch (status) {
        WithdrawalStatus.pending => (
          'Menunggu persetujuan',
          MBadgeTone.warning,
          Icons.schedule_rounded,
        ),
        WithdrawalStatus.approved => (
          'Disetujui',
          MBadgeTone.info,
          Icons.thumb_up_rounded,
        ),
        WithdrawalStatus.paid => (
          'Sudah ditransfer',
          MBadgeTone.success,
          Icons.check_circle_rounded,
        ),
        WithdrawalStatus.rejected => (
          'Penarikan ditolak',
          MBadgeTone.danger,
          Icons.cancel_rounded,
        ),
      },
      at: withdrawal.settledAt ?? withdrawal.createdAt,
      amount: withdrawal.amount,
      body: status == WithdrawalStatus.rejected
          ? 'Uangnya kembali ke saldo kamu.'
          : '$bank $accountNumber\na.n. $accountOwner',
      note: switch (status) {
        WithdrawalStatus.pending =>
          'Sudah dipotong dari saldo. Kalau ditolak admin, uangnya '
              'kembali ke saldo.',
        WithdrawalStatus.approved =>
          'Sudah dipotong dari saldo. Kami kabari di sini setelah '
              'admin mentransfernya.',
        WithdrawalStatus.paid =>
          'Nomor referensi bank: ${withdrawal.reference}',
        WithdrawalStatus.rejected => 'Alasan: ${withdrawal.reason}',
      },
      onSeen: status.isOpen
          ? null
          : () =>
                ref.read(balanceRepoProvider).markWithdrawalSeen(withdrawal.id),
    );
  }
}
