import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

import 'product_detail_controller.dart';
import 'product_form.dart';

/// Changes only the stock, without opening the whole form. Closes with true once saved.
class ProductStockSheet extends ConsumerStatefulWidget {
  const ProductStockSheet({super.key, required this.productId});

  final String? productId;

  @override
  ConsumerState<ProductStockSheet> createState() => _ProductStockSheetState();
}

class _ProductStockSheetState extends ConsumerState<ProductStockSheet> {
  static const _most = 999999;

  late final _provider = productDetailProvider(widget.productId);
  late final _text = TextEditingController(
    text: '${ref.read(_provider).requireValue.product.stockCount}',
  );
  bool _saving = false;
  String? _error;

  /// Null while the field is empty.
  int? get _count => int.tryParse(_text.text);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _step(int by) =>
      setState(() => _text.text = '${((_count ?? 0) + by).clamp(0, _most)}');

  Future<void> _save(int count) async {
    final navigator = Navigator.of(context);
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(_provider.notifier).setStock(count);
      if (mounted) navigator.pop(true);
    } catch (e) {
      // Shown here, as a message at the bottom would be behind this sheet.
      if (mounted) setState(() => _error = AppException.messageOf(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = ref.watch(_provider).requireValue.product.stockCount;
    final count = _count;
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(12.r),
      borderSide: BorderSide(color: color, width: 1.5),
    );
    return SingleChildScrollView(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          MSheetHeader(
            title: 'Ubah stok',
            subtitle: 'Sekarang ${now.toFormatThousand}',
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 20.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    _StepButton(
                      label: 'Kurangi satu',
                      icon: Icons.remove_rounded,
                      onPressed: _saving || (count ?? 0) == 0
                          ? null
                          : () => _step(-1),
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: TextField(
                        controller: _text,
                        enabled: !_saving,
                        // So typing replaces the number: behind a 20, "21" would become 2021.
                        onTap: () => _text.selection = TextSelection(
                          baseOffset: 0,
                          extentOffset: _text.text.length,
                        ),
                        textAlign: TextAlign.center,
                        keyboardType: TextInputType.number,
                        inputFormatters: wholeNumber,
                        onChanged: (_) => setState(() {}),
                        style: context.text.h1.tabular,
                        decoration: InputDecoration(
                          hintText: '0',
                          contentPadding: EdgeInsets.symmetric(vertical: 12.h),
                          border: border(context.colors.fieldBorder),
                          enabledBorder: border(context.colors.fieldBorder),
                          disabledBorder: border(context.colors.border),
                          focusedBorder: border(context.colors.brand),
                        ),
                      ),
                    ),
                    SizedBox(width: 12.w),
                    _StepButton(
                      label: 'Tambah satu',
                      icon: Icons.add_rounded,
                      onPressed: _saving || (count ?? 0) == _most
                          ? null
                          : () => _step(1),
                    ),
                  ],
                ),
                if (_error case final error?) ...[
                  SizedBox(height: 12.h),
                  Text(
                    error,
                    textAlign: TextAlign.center,
                    style: context.text.small.copyWith(
                      color: context.colors.danger,
                    ),
                  ),
                ],
                SizedBox(height: 20.h),
                MButton(
                  label: 'Simpan stok',
                  size: MButtonSize.lg,
                  full: true,
                  loading: _saving,
                  onPressed: _saving || count == null || count == now
                      ? null
                      : () => _save(count),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => IconButton.outlined(
    tooltip: label,
    onPressed: onPressed,
    icon: Icon(icon),
    style: IconButton.styleFrom(
      fixedSize: Size.square(56.w),
      foregroundColor: context.colors.inkHi,
      side: BorderSide(color: context.colors.fieldBorder, width: 1.5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
    ),
  );
}
