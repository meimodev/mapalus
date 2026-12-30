import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_partner/app/modules/balance/balance_controller.dart';
import 'package:mapalus_partner/app/widgets/widgets.dart';

/// On the dashboard: how the withdrawal ended, until they close it. This is how they hear of it
/// without WhatsApp, also when the push did not arrive. Small, because the orders at hand go first.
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
    return Padding(
      padding: EdgeInsets.only(bottom: BaseSize.h16),
      child: Semantics(
        liveRegion: true,
        child: MToast(
          tone: paid ? MToastTone.success : MToastTone.danger,
          icon: paid ? Icons.check_circle_rounded : Icons.cancel_rounded,
          title: paid
              ? '$amount sudah ditransfer'
              : 'Penarikan $amount ditolak',
          message: paid
              ? '${withdrawal.bank} ${withdrawal.accountNumber}'
              : 'Uangnya ada di saldo. Alasan: ${withdrawal.reason}',
          onClose: () => tryOrTell(
            context,
            () =>
                ref.read(balanceRepoProvider).markWithdrawalSeen(withdrawal.id),
          ),
        ),
      ),
    );
  }
}

/// Under the balance: the withdrawal while it waits for the admin, and how it ended until it is read.
class WithdrawalCard extends ConsumerWidget {
  const WithdrawalCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final withdrawal = ref.watch(currentWithdrawalProvider);
    if (withdrawal == null) return const SizedBox.shrink();
    final Withdrawal(:status, :bank, :accountNumber, :accountOwner) =
        withdrawal;

    final (title, tone, icon) = switch (status) {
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
    };
    final quiet = context.text.small.copyWith(color: context.colors.inkLo);

    return Padding(
      padding: EdgeInsets.only(bottom: BaseSize.h16),
      child: Semantics(
        liveRegion: true,
        child: MCard(
          padding: EdgeInsets.all(BaseSize.w16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: BaseSize.w12,
                runSpacing: BaseSize.h4,
                children: [
                  MBadge(label: title, tone: tone, leading: Icon(icon)),
                  Text(
                    (withdrawal.settledAt ?? withdrawal.createdAt).EddMMMHHmm,
                    style: quiet,
                  ),
                ],
              ),
              Gap.h12,
              Text(
                withdrawal.amount.formatBalance(),
                // Smaller than the balance above it.
                style: context.text.h2.tabular,
              ),
              Gap.h4,
              Text(
                status == WithdrawalStatus.rejected
                    ? 'Uangnya ada di saldo kamu.'
                    : '$bank $accountNumber\na.n. $accountOwner',
                style: context.text.body,
              ),
              Gap.h4,
              Text(switch (status) {
                WithdrawalStatus.pending =>
                  'Saldo baru dipotong setelah admin menyetujui. Pastikan '
                      'saldonya masih cukup.',
                WithdrawalStatus.approved =>
                  'Sudah dipotong dari saldo. Kami kabari di sini setelah '
                      'admin mentransfernya.',
                WithdrawalStatus.paid =>
                  'Nomor referensi bank: ${withdrawal.reference}',
                WithdrawalStatus.rejected => 'Alasan: ${withdrawal.reason}',
              }, style: quiet),
              if (!status.isOpen) ...[
                Gap.h16,
                AsyncButton(
                  label: 'Oke, mengerti',
                  variant: MButtonVariant.secondary,
                  action: () => ref
                      .read(balanceRepoProvider)
                      .markWithdrawalSeen(withdrawal.id),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
