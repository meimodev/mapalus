import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

import '../../shared/admin_theme.dart';
import '../../shared/admin_widgets.dart';
import '../../shared/list_window.dart';
import 'balances_screen.dart' show FormDialog, ownerBalanceProvider;

/// What an admin still has to approve or transfer, the oldest first. Also on the dashboard.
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
class WithdrawalsView extends ConsumerWidget {
  const WithdrawalsView({super.key});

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
          children: [
            Text(
              'Setujui dulu, karena saat itu saldonya dipotong. Setelah itu transfer dari '
              'rekening Mapalus, lalu catat di sini. Kurir atau toko langsung diberi '
              'tahu di aplikasinya.',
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
    // The database refuses it as well: they may have spent it since they asked.
    final short = !approved && left != null && left < amount;
    // A shop's account is in the name of its owner, so there it says nothing.
    final otherName =
        partnerId == null &&
        name.trim().toLowerCase() != accountOwner.trim().toLowerCase();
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
        if (otherName)
          Text(
            'Nama rekening berbeda dari nama kurir. Pastikan dulu.',
            style: context.adminText.small.copyWith(
              color: context.colors.warning,
            ),
          ),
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
          'Saldo sekarang ${left?.formatBalance() ?? '—'}',
          style: context.adminText.small,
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
          if (short) ...[
            Text(
              'Saldonya sudah terpakai dan tidak cukup lagi. Tolak penarikan ini, atau '
              'tunggu sampai saldonya cukup.',
              style: context.adminText.small.copyWith(
                color: context.colors.danger,
              ),
            ),
            const SizedBox(height: AdminSpace.x3),
          ],
          Wrap(
            spacing: AdminSpace.x3,
            runSpacing: AdminSpace.x3,
            children: [
              if (approved)
                AdminButton(
                  label: 'Catat transfer',
                  onPressed: () => open(_PaidDialog(withdrawal)),
                )
              else
                AdminButton(
                  label: 'Setujui',
                  // A second tap is harmless: it is approved once.
                  onPressed: left == null || short
                      ? null
                      : () => tryOrTell(
                          context,
                          () => ref
                              .read(balanceRepoProvider)
                              .approveWithdrawal(withdrawal.id),
                        ),
                ),
              AdminButton(
                label: 'Tolak',
                variant: AdminButtonVariant.danger,
                onPressed: () => open(_RejectDialog(withdrawal)),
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
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AdminSpace.x3),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  // Empty once they have deleted their account.
                  withdrawal.name.isEmpty ? 'Akun dihapus' : withdrawal.name,
                  style: context.adminText.bodyStrong,
                ),
                SelectableText(
                  [
                    if (withdrawal.settledAt case final at?)
                      at.toStringFormatted('dd/MM/yyyy HH:mm'),
                    if (withdrawal.bank.isNotEmpty)
                      '${withdrawal.bank} ${withdrawal.accountNumber}',
                    paid ? 'Ref ${withdrawal.reference}' : withdrawal.reason,
                  ].join(' · '),
                  style: context.adminText.small,
                ),
              ],
            ),
          ),
          const SizedBox(width: AdminSpace.x3),
          paid
              ? AdminStatusBadge(
                  label: 'Ditransfer',
                  icon: Icons.check_circle_outline,
                  color: context.colors.success,
                  soft: context.colors.successSoft,
                )
              : AdminStatusBadge(
                  label: 'Ditolak',
                  icon: Icons.cancel_outlined,
                  color: context.colors.danger,
                  soft: context.colors.dangerSoft,
                ),
          SizedBox(
            width: 140,
            child: Text(
              withdrawal.amount.formatBalance(),
              textAlign: TextAlign.right,
              style: context.adminText.bodyStrong.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PaidDialog extends ConsumerStatefulWidget {
  const _PaidDialog(this.withdrawal);
  final Withdrawal withdrawal;

  @override
  ConsumerState<_PaidDialog> createState() => _PaidDialogState();
}

class _PaidDialogState extends ConsumerState<_PaidDialog> {
  final _reference = TextEditingController();

  @override
  void dispose() {
    _reference.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.withdrawal;
    return FormDialog(
      title: 'Catat transfer · ${w.name}',
      confirm: 'Catat ${w.amount.formatBalance()}',
      onConfirm: () => ref
          .read(balanceRepoProvider)
          .completeWithdrawal(w.id, reference: _reference.text),
      children: [
        Text(
          'Catat hanya setelah ${w.amount.formatBalance()} terkirim ke ${w.bank} '
          '${w.accountNumber} a.n. ${w.accountOwner}. ${w.name} langsung diberi tahu, '
          'dan ini tidak bisa dibatalkan.',
          style: context.adminText.small,
        ),
        AdminTextField(controller: _reference, label: 'Nomor referensi bank'),
      ],
    );
  }
}

class _RejectDialog extends ConsumerStatefulWidget {
  const _RejectDialog(this.withdrawal);
  final Withdrawal withdrawal;

  @override
  ConsumerState<_RejectDialog> createState() => _RejectDialogState();
}

class _RejectDialogState extends ConsumerState<_RejectDialog> {
  final _reason = TextEditingController();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.withdrawal;
    return FormDialog(
      title: 'Tolak penarikan · ${w.name}',
      confirm: 'Tolak penarikan',
      onConfirm: () => ref
          .read(balanceRepoProvider)
          .rejectWithdrawal(w.id, reason: _reason.text),
      children: [
        Text(
          w.status == WithdrawalStatus.approved
              ? 'Jangan tolak jika uangnya sudah ditransfer. '
                    '${w.amount.formatBalance()} kembali ke saldonya.'
              : 'Saldonya belum dipotong, jadi tidak berubah.',
          style: context.adminText.small,
        ),
        AdminTextField(
          controller: _reason,
          label: 'Alasan (terlihat oleh ${w.name})',
        ),
      ],
    );
  }
}
