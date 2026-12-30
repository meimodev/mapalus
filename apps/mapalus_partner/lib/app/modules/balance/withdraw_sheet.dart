import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_partner/app/modules/balance/balance_controller.dart';
import 'package:mapalus_partner/app/modules/balance/bank_account_fields.dart';
import 'package:mapalus_partner/app/modules/home/products/product_form.dart'
    show Thousands;
import 'package:mapalus_partner/app/modules/kurir/kurir_controller.dart';
import 'package:uuid/uuid.dart';

/// Asks an admin to transfer some or all of the balance to a bank account.
class WithdrawSheet extends ConsumerStatefulWidget {
  const WithdrawSheet({super.key});

  @override
  ConsumerState<WithdrawSheet> createState() => _WithdrawSheetState();
}

class _WithdrawSheetState extends ConsumerState<WithdrawSheet> {
  // Kept while this is open, so trying again after a lost answer asks once.
  final _id = const Uuid().v4();
  final _amount = TextEditingController();

  /// The account of last time, or else the one a kurir signed up with: then only the amount is left to fill in.
  late final _account = _known();
  late bool _editAccount = !_account.isComplete;

  BankAccountInput _known() {
    if (ref.read(myWithdrawalsProvider).value?.firstOrNull case final last?) {
      return BankAccountInput(
        bank: last.bank,
        number: last.accountNumber,
        owner: last.accountOwner,
      );
    }
    // Not for the balance of a shop that the same person runs.
    final kurir = ref.read(balanceOwnerProvider)?.driverId != null;
    final driver = kurir ? ref.read(currentDriverProvider).value : null;
    return BankAccountInput(
      bank: driver?.bank,
      number: driver?.accountNumber,
      owner: driver?.accountOwner,
    );
  }

  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    _account.dispose();
    super.dispose();
  }

  void _changed([String? _]) => setState(() => _error = null);

  Future<void> _send(double amount) async {
    final navigator = Navigator.of(context);
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await ref
          .read(balanceRepoProvider)
          .requestWithdrawal(
            _id,
            amount: amount,
            bank: _account.bank,
            accountNumber: _account.number,
            accountOwner: _account.owner,
            partnerId: ref.read(balanceOwnerProvider)?.partnerId,
          );
      if (mounted) navigator.pop();
    } catch (e) {
      // Shown here, as a message at the bottom would be behind this sheet.
      if (mounted) setState(() => _error = AppException.messageOf(e));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final balance = ref.watch(myBalanceProvider).value?.amount ?? 0;
    final amount = double.tryParse(_amount.text.replaceAll('.', '')) ?? 0;
    final tooMuch = amount > balance;
    final complete = amount > 0 && !tooMuch && _account.isComplete;

    return SingleChildScrollView(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          MSheetHeader(
            title: 'Tarik saldo',
            subtitle: 'Saldo kamu ${balance.formatBalance()}',
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 20.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                MField(
                  label: 'Jumlah',
                  placeholder: '0',
                  controller: _amount,
                  enabled: !_sending,
                  leading: Text('Rp', style: context.text.body),
                  trailing: TextButton(
                    onPressed: _sending
                        ? null
                        : () {
                            _amount.text = balance.toFormatThousand;
                            _changed();
                          },
                    child: const Text('Tarik semua'),
                  ),
                  error: tooMuch
                      ? 'Paling banyak ${balance.formatBalance()}'
                      : null,
                  keyboardType: TextInputType.number,
                  inputFormatters: [Thousands()],
                  onChanged: _changed,
                ),
                Gap.h16,
                if (_editAccount)
                  BankAccountFields(
                    _account,
                    enabled: !_sending,
                    onChanged: _changed,
                  )
                else
                  _Account(
                    title: '${_account.bank} ${_account.number}',
                    owner: _account.owner,
                    onEdit: _sending
                        ? null
                        : () => setState(() => _editAccount = true),
                  ),
                if (_error case final error?) ...[
                  Gap.h12,
                  Text(
                    error,
                    textAlign: TextAlign.center,
                    style: context.text.small.copyWith(
                      color: context.colors.danger,
                    ),
                  ),
                ],
                Gap.h20,
                // The amount on the button is the last look before it is asked for.
                MButton(
                  label: amount > 0 && !tooMuch
                      ? 'Tarik ${amount.formatBalance()}'
                      : 'Tarik saldo',
                  size: MButtonSize.lg,
                  full: true,
                  loading: _sending,
                  onPressed: _sending || !complete ? null : () => _send(amount),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Account extends StatelessWidget {
  const _Account({
    required this.title,
    required this.owner,
    required this.onEdit,
  });

  final String title;
  final String owner;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Ke rekening',
              style: context.text.small.copyWith(color: context.colors.inkLo),
            ),
            Text(title, style: context.text.bodyStrong.tabular),
            Text('a.n. $owner', style: context.text.body),
          ],
        ),
      ),
      Gap.w12,
      TextButton(onPressed: onEdit, child: const Text('Ubah')),
    ],
  );
}
