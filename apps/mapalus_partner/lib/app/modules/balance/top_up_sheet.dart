import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_partner/app/modules/balance/balance_controller.dart';
import 'package:mapalus_partner/app/modules/balance/copy_line.dart';
import 'package:mapalus_partner/app/modules/home/products/product_form.dart'
    show Thousands;
import 'package:mapalus_partner/app/widgets/photo_field.dart';
import 'package:uuid/uuid.dart';

/// The courier or shop transfers to Mapalus, then asks an admin to add it to the balance.
class TopUpSheet extends ConsumerStatefulWidget {
  const TopUpSheet({super.key});

  @override
  ConsumerState<TopUpSheet> createState() => _TopUpSheetState();
}

class _TopUpSheetState extends ConsumerState<TopUpSheet> {
  // Kept while this is open, so trying again after a lost answer asks once.
  final _id = const Uuid().v4();
  final _amount = TextEditingController();
  File? _proof;
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _send(BalanceOwner owner, double amount, File proof) async {
    final navigator = Navigator.of(context);
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await ref
          .read(balanceRepoProvider)
          .requestTopUp(_id, owner: owner, amount: amount, proof: proof);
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
    final settings = ref.watch(balanceSettingsProvider);
    final owner = ref.watch(balanceOwnerProvider);
    final amount = double.tryParse(_amount.text.replaceAll('.', '')) ?? 0;
    final fits = amount >= TopUp.least && amount <= TopUp.most;
    final proof = _proof;

    return SingleChildScrollView(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const MSheetHeader(
            title: 'Isi saldo',
            subtitle: 'Transfer dulu, lalu kirim buktinya di sini',
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 20.h),
            child: settings.isLoading
                ? const Center(child: MLoading())
                : !settings.hasError && settings.requireValue.canTopUp
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _Destination(settings.requireValue),
                      Gap.h20,
                      MField(
                        label: 'Jumlah yang ditransfer',
                        placeholder: '0',
                        hint:
                            '${TopUp.least.formatBalance()} sampai '
                            '${TopUp.most.formatBalance()}',
                        controller: _amount,
                        enabled: !_sending,
                        leading: Text('Rp', style: context.text.body),
                        error: amount > TopUp.most
                            ? 'Paling banyak ${TopUp.most.formatBalance()}'
                            : null,
                        keyboardType: TextInputType.number,
                        inputFormatters: [Thousands()],
                        onChanged: (_) => setState(() => _error = null),
                      ),
                      Gap.h16,
                      Text(
                        'Foto bukti transfer',
                        // As the label of a field.
                        style: context.text.bodyStrong.copyWith(
                          fontSize: 13.sp,
                          height: 16 / 13,
                        ),
                      ),
                      Gap.h8,
                      IgnorePointer(
                        ignoring: _sending,
                        // The empty photo has the color of the sheet.
                        child: DecoratedBox(
                          position: DecorationPosition.foreground,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16.r),
                            border: Border.all(color: context.colors.border),
                          ),
                          child: PhotoField(
                            file: proof,
                            icon: Icons.receipt_long_rounded,
                            name: 'Bukti transfer',
                            onPicked: (file) => setState(() {
                              _proof = file;
                              _error = null;
                            }),
                          ),
                        ),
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
                      // The amount on the button is the last look before it is sent.
                      MButton(
                        label: fits
                            ? 'Kirim bukti ${amount.formatBalance()}'
                            : 'Kirim bukti',
                        size: MButtonSize.lg,
                        full: true,
                        loading: _sending,
                        onPressed:
                            _sending || !fits || proof == null || owner == null
                            ? null
                            : () => _send(owner, amount, proof),
                      ),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        settings.hasError
                            ? AppException.messageOf(settings.error!)
                            : 'Rekening tujuan belum diatur admin. Coba lagi '
                                  'nanti.',
                        style: context.text.body,
                      ),
                      Gap.h16,
                      MButton(
                        label: 'Coba lagi',
                        variant: MButtonVariant.secondary,
                        full: true,
                        onPressed: () =>
                            ref.invalidate(balanceSettingsProvider),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

/// Where the money goes. Copied, because a number typed over by hand is how money ends up with a stranger.
class _Destination extends StatelessWidget {
  const _Destination(this.settings);
  final BalanceSettings settings;

  @override
  Widget build(BuildContext context) => MCard(
    padding: EdgeInsets.all(BaseSize.w16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Transfer ke ${settings.bank}',
          style: context.text.small.copyWith(color: context.colors.inkLo),
        ),
        CopyLine(
          settings.accountNumber,
          tooltip: 'Salin nomor rekening',
          style: context.text.h3.tabular,
        ),
        Text('a.n. ${settings.accountOwner}', style: context.text.body),
      ],
    ),
  );
}
