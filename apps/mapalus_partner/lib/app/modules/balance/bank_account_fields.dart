import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

/// A bank account while it is typed in.
class BankAccountInput {
  BankAccountInput({String? bank, String? number, String? owner})
    : _bank = TextEditingController(text: bank),
      _number = TextEditingController(text: number),
      _owner = TextEditingController(text: owner);

  final TextEditingController _bank, _number, _owner;

  String get bank => _bank.text.trim();
  String get number => _number.text;
  String get owner => _owner.text.trim();
  bool get isComplete =>
      bank.isNotEmpty && number.length >= 6 && owner.isNotEmpty;

  void dispose() {
    _bank.dispose();
    _number.dispose();
    _owner.dispose();
  }
}

/// Where Mapalus transfers to: at sign-up and when withdrawing.
class BankAccountFields extends StatelessWidget {
  const BankAccountFields(
    this.input, {
    super.key,
    this.enabled = true,
    required this.onChanged,
  });

  final BankAccountInput input;
  final bool enabled;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      MField(
        label: 'Bank',
        placeholder: 'Contoh: BRI',
        controller: input._bank,
        enabled: enabled,
        textInputAction: TextInputAction.next,
        inputFormatters: [LengthLimitingTextInputFormatter(40)],
        onChanged: onChanged,
      ),
      Gap.h16,
      MField(
        label: 'Nomor rekening',
        controller: input._number,
        enabled: enabled,
        keyboardType: TextInputType.number,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(20),
        ],
        onChanged: onChanged,
      ),
      Gap.h16,
      MField(
        label: 'Nama pemilik rekening',
        hint: 'Sama seperti di buku rekening',
        controller: input._owner,
        enabled: enabled,
        inputFormatters: [LengthLimitingTextInputFormatter(100)],
        onChanged: onChanged,
      ),
    ],
  );
}
