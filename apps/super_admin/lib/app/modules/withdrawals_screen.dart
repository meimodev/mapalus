import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

import '../../shared/admin_theme.dart';
import '../../shared/admin_widgets.dart';
import '../../shared/list_window.dart';
import 'balances_screen.dart' show AskDialog, ownerBalanceProvider;

/// What an admin still has to approve or transfer, the oldest first. Also on the dashboard, and counted in the side rail.
final openWithdrawalsProvider = StreamProvider.autoDispose<List<Withdrawal>>(
  (ref) => ref
      .watch(balanceRepoProvider)
      .watchWithdrawals(
        statuses: const [WithdrawalStatus.pending, WithdrawalStatus.approved],
      )
      .map((rows) => rows.reversed.toList()),
);

const _settledList = 'withdrawals';

final _settledProvider = StreamProvider.autoDispose<ListPage<Withdrawal>>((
  ref,
) {
  final window = ref.watch(listWindowProvider(_settledList));
  return ref
      .watch(balanceRepoProvider)
      .watchWithdrawals(
        statuses: const [WithdrawalStatus.paid, WithdrawalStatus.rejected],
        limit: window.rows + 1,
      )
      .map((rows) => pageOf(rows, window));
});

/// Penarikan — couriers and shops who want their balance on their bank account (ADR-0019). Everything the transfer
/// needs is on the card, so nobody has to be chosen first.
class WithdrawalsScreen extends ConsumerWidget {
  const WithdrawalsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pending = ref.watch(openWithdrawalsProvider);
    final settled = ref.watch(_settledProvider);
    return pending.when(
      skipError: true, // keep what we have while it retries
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => AdminEmptyState(
        icon: Icons.error_outline,
        title: 'Gagal memuat penarikan',
        subtitle: AppException.messageOf(e),
      ),
      data: (pending) {
        final page = settled.value;
        return ListView(
          padding: const EdgeInsets.all(AdminSpace.x6),
          children: [
            Text(
              'Jumlahnya sudah dipotong dari saldo saat diminta. Setujui, transfer dari '
              'rekening Mapalus, lalu catat di sini. Kalau ditolak, uangnya kembali ke '
              'saldo. Kurir atau toko langsung diberi tahu di aplikasinya.',
              style: context.adminText.body,
            ),
            const SizedBox(height: AdminSpace.x4),
            if (pending.isEmpty)
              AdminCard(
                child: Text(
                  'Tidak ada penarikan yang perlu diproses.',
                  style: context.adminText.body,
                ),
              ),
            for (final withdrawal in pending) ...[
              _OpenCard(withdrawal, key: ValueKey(withdrawal.id)),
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
                'Belum ada penarikan yang selesai.',
                style: context.adminText.small,
              )
            else
              AdminCard(
                padding: const EdgeInsets.symmetric(horizontal: AdminSpace.x5),
                child: Column(
                  children: [
                    for (final (i, withdrawal) in page.rows.indexed) ...[
                      if (i > 0)
                        Divider(height: 1, color: context.colors.border),
                      _SettledRow(withdrawal),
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
  const _OpenCard(this.withdrawal, {super.key});
  final Withdrawal withdrawal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Withdrawal(
      :driverId,
      :partnerId,
      :name,
      :phone,
      :accountOwner,
      :accountNumber,
      :amount,
    ) = withdrawal;
    final left = ref
        .watch(ownerBalanceProvider((driverId: driverId, partnerId: partnerId)))
        .value
        ?.amount;
    final approved = withdrawal.status == WithdrawalStatus.approved;
    void open(Widget dialog) =>
        showDialog<void>(context: context, builder: (_) => dialog);

    final transfer = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        approved
            ? AdminStatusBadge(
                label: 'Siap ditransfer',
                icon: Icons.send_outlined,
                color: context.colors.success,
                soft: context.colors.successSoft,
              )
            : AdminStatusBadge(
                label: 'Perlu persetujuan',
                icon: Icons.schedule,
                color: context.colors.warning,
                soft: context.colors.warningSoft,
              ),
        const SizedBox(height: AdminSpace.x2),
        _Copyable(
          amount.formatBalance(),
          copy: '${amount.toInt()}',
          tooltip: 'Salin jumlah',
          style: context.adminText.h1.copyWith(
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        _Copyable(
          '${withdrawal.bank} $accountNumber',
          copy: accountNumber,
          tooltip: 'Salin nomor rekening',
          style: context.adminText.bodyStrong,
        ),
        Text('a.n. $accountOwner', style: context.adminText.body),
        // A shop's account is in the name of its owner, so there it says nothing.
        if (partnerId == null)
          OtherNameWarning(name: name, owner: accountOwner),
      ],
    );
    final courier = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(name, style: context.adminText.bodyStrong),
        Text(
          partnerId == null ? 'Kurir' : 'Toko',
          style: context.adminText.small,
        ),
        if (phone.isNotEmpty)
          SelectableText(phone, style: context.adminText.body),
        Text(
          'Diminta ${withdrawal.createdAt.toStringFormatted('dd/MM/yyyy HH:mm')}',
          style: context.adminText.small,
        ),
        Text(
          'Sisa saldo ${left?.formatBalance() ?? '—'}',
          style: context.adminText.small.copyWith(
            color: (left ?? 0) < 0 ? context.colors.danger : null,
          ),
        ),
        // Something was corrected after they asked. It may still be right to pay, so nothing is blocked.
        if ((left ?? 0) < 0)
          Text(
            'Saldo di bawah nol: mentransfer penuh berarti kelebihan bayar. '
            'Pastikan dulu.',
            style: context.adminText.small.copyWith(
              color: context.colors.danger,
            ),
          ),
      ],
    );

    return AdminCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 3, child: transfer),
              const SizedBox(width: AdminSpace.x5),
              Expanded(flex: 2, child: courier),
            ],
          ),
          const SizedBox(height: AdminSpace.x5),
          Wrap(
            spacing: AdminSpace.x3,
            runSpacing: AdminSpace.x3,
            children: [
              if (approved)
                AdminButton(
                  label: 'Catat transfer',
                  onPressed: () => open(
                    AskDialog(
                      title: 'Catat transfer · $name',
                      text:
                          'Catat hanya setelah ${amount.formatBalance()} terkirim ke '
                          '${withdrawal.bank} $accountNumber a.n. $accountOwner. $name langsung diberi tahu, '
                          'dan ini tidak bisa dibatalkan.',
                      label: 'Nomor referensi bank',
                      confirm: 'Catat ${amount.formatBalance()}',
                      onConfirm: (reference) => ref
                          .read(balanceRepoProvider)
                          .completeWithdrawal(
                            withdrawal.id,
                            reference: reference,
                          ),
                    ),
                  ),
                )
              else
                AdminButton(
                  label: 'Setujui',
                  // A second tap is harmless: it is approved once.
                  onPressed: () => tryOrTell(
                    context,
                    () => ref
                        .read(balanceRepoProvider)
                        .approveWithdrawal(withdrawal.id),
                  ),
                ),
              AdminButton(
                label: 'Tolak',
                variant: AdminButtonVariant.danger,
                onPressed: () => open(
                  AskDialog(
                    title: 'Tolak penarikan · $name',
                    text:
                        'Jangan tolak jika uangnya sudah ditransfer. '
                        '${amount.formatBalance()} kembali ke saldonya.',
                    label: 'Alasan (terlihat oleh $name)',
                    confirm: 'Tolak penarikan',
                    onConfirm: (reason) => ref
                        .read(balanceRepoProvider)
                        .rejectWithdrawal(withdrawal.id, reason: reason),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Typing an account number over by hand is how money ends up with a stranger.
class _Copyable extends StatelessWidget {
  const _Copyable(
    this.text, {
    required this.copy,
    required this.tooltip,
    required this.style,
  });

  final String text;
  final String copy;
  final String tooltip;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Flexible(child: SelectableText(text, style: style)),
      IconButton(
        tooltip: tooltip,
        visualDensity: VisualDensity.compact,
        icon: const Icon(Icons.copy_outlined, size: 18),
        color: context.colors.inkLo,
        onPressed: () async {
          final messenger = ScaffoldMessenger.of(context);
          await Clipboard.setData(ClipboardData(text: copy));
          messenger.showSnackBar(SnackBar(content: Text('$copy disalin')));
        },
      ),
    ],
  );
}

class _SettledRow extends StatelessWidget {
  const _SettledRow(this.withdrawal);
  final Withdrawal withdrawal;

  @override
  Widget build(BuildContext context) {
    final paid = withdrawal.status == WithdrawalStatus.paid;
    return SettledRow(
      name: withdrawal.name,
      details: [
        if (withdrawal.settledAt case final at?)
          at.toStringFormatted('dd/MM/yyyy HH:mm'),
        if (withdrawal.bank.isNotEmpty)
          '${withdrawal.bank} ${withdrawal.accountNumber}',
        paid ? 'Ref ${withdrawal.reference}' : withdrawal.reason,
      ].join(' · '),
      success: paid ? 'Ditransfer' : null,
      amount: withdrawal.amount.formatBalance(),
    );
  }
}
