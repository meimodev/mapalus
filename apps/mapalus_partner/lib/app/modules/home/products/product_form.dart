import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

import 'product_detail_controller.dart';
import 'product_detail_screen.dart';
import 'product_detail_state.dart';
import 'products_screen.dart';

/// Adds a product or changes one.
class ProductForm extends ConsumerStatefulWidget {
  const ProductForm({super.key, required this.productId, required this.state});

  final String? productId;
  final ProductDetailState state;

  @override
  ConsumerState<ProductForm> createState() => _ProductFormState();
}

class _ProductFormState extends ConsumerState<ProductForm> {
  Product get _product => widget.state.product;

  /// Only a new product goes back to the list, and shows no 0 for a stock nobody typed.
  late final bool _isNew = widget.state.mode == ProductDetailMode.add;
  late final _name = TextEditingController(text: _product.name);
  late final _description = TextEditingController(text: _product.description);
  late final _price = TextEditingController(
    text: _product.price > 0 ? _product.price.toFormatThousand : '',
  );
  late final _stock = TextEditingController(
    text: _isNew ? '' : '${_product.stockCount}',
  );
  late final _weight = TextEditingController(
    text: _product.weight > 0 ? '${_product.weight.toInt()}' : '',
  );
  final _nameKey = GlobalKey();
  final _priceKey = GlobalKey();
  final _weightKey = GlobalKey();

  /// Problems show only once saving was tried.
  bool _tried = false;

  ProductDetail get _form =>
      ref.read(productDetailProvider(widget.productId).notifier);

  @override
  void dispose() {
    for (final text in [_name, _description, _price, _stock, _weight]) {
      text.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    final problem = _product.nameProblem != null
        ? _nameKey
        : _product.priceProblem != null
        ? _priceKey
        : _product.weightProblem != null
        ? _weightKey
        : null;
    if (problem != null) {
      setState(() => _tried = true);
      await Scrollable.ensureVisible(
        problem.currentContext!,
        alignment: 0.1,
        duration: const Duration(milliseconds: 250),
      );
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    // Once saved, the product shows in place of this form.
    if (!await _form.save()) return;
    messenger.showSnackBar(
      SnackBar(
        content: Text(_isNew ? 'Produk ditambahkan.' : 'Perubahan disimpan.'),
      ),
    );
    if (_isNew) navigator.pop();
  }

  Future<void> _leave() async {
    if (widget.state.isSaving) return;
    if (_form.isChanged) {
      final leave = await showMSheet<bool>(
        context: context,
        builder: (_) => const _DiscardSheet(),
      );
      if (leave != true || !mounted) return;
    }
    if (_isNew) {
      Navigator.pop(context);
    } else {
      _form.discard();
    }
  }

  @override
  Widget build(BuildContext context) {
    final saving = widget.state.isSaving;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        backgroundColor: context.colors.canvas,
        appBar: MAppBar(
          title: _isNew ? 'Tambah produk' : 'Ubah produk',
          onBack: _leave,
        ),
        body: Column(
          children: [
            Expanded(
              child: AbsorbPointer(
                absorbing: saving,
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 32.h),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: _fields(context),
                  ),
                ),
              ),
            ),
            ProductActionBar(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (widget.state.errorMessage case final error?) ...[
                    Text(
                      error,
                      textAlign: TextAlign.center,
                      style: context.text.small.copyWith(
                        color: context.colors.danger,
                      ),
                    ),
                    SizedBox(height: 12.h),
                  ],
                  MButton(
                    label: _isNew ? 'Tambah produk' : 'Simpan perubahan',
                    size: MButtonSize.lg,
                    full: true,
                    loading: saving,
                    onPressed: saving ? null : _save,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _fields(BuildContext context) {
    final gap = SizedBox(height: 16.h);
    Widget title(String text) => Padding(
      padding: EdgeInsets.only(top: 32.h, bottom: 16.h),
      child: Text(text, style: context.text.h3),
    );
    final unit = _product.unit?.translate.toLowerCase();
    return [
      _Photo(state: widget.state, onPicked: _form.setImageFile),
      SizedBox(height: 24.h),
      MField(
        key: _nameKey,
        label: 'Nama produk',
        placeholder: 'Misalnya Nasi Kuning Cakalang',
        controller: _name,
        textInputAction: TextInputAction.next,
        error: _tried ? _product.nameProblem : null,
        onChanged: (text) => _form.updateField(name: text),
      ),
      gap,
      _Labelled(
        label: 'Jenis',
        child: _Choices(
          values: ProductType.values,
          chosen: _product.type,
          name: (type) => type.translate,
          onChosen: (type) => _form.updateField(type: type),
        ),
      ),
      gap,
      _CategoryField(
        chosen: _product.category,
        categories: widget.state.categories,
        onChosen: (category) => _form.updateField(category: category),
      ),
      gap,
      MField(
        label: 'Deskripsi',
        placeholder: 'Isi, rasa, atau ukurannya',
        controller: _description,
        multiline: true,
        onChanged: (text) => _form.updateField(description: text),
      ),
      title('Harga'),
      _Labelled(
        label: 'Dijual per',
        child: _Choices(
          values: ProductUnit.values,
          chosen: _product.unit,
          name: (unit) => unit.translate,
          onChosen: (unit) {
            _form.updateField(unit: unit);
            if (unit == ProductUnit.kilogram) {
              _weight.text = '1000';
              _form.updateField(weight: 1000);
            }
          },
        ),
      ),
      gap,
      MField(
        key: _priceKey,
        label: unit == null ? 'Harga' : 'Harga per $unit',
        placeholder: '0',
        controller: _price,
        leading: Text('Rp', style: context.text.bodyLg),
        keyboardType: TextInputType.number,
        inputFormatters: [_Thousands()],
        error: _tried ? _product.priceProblem : null,
        onChanged: (text) => _form.updateField(
          price: double.tryParse(text.replaceAll('.', '')) ?? 0,
        ),
      ),
      // Laundry is a service, so it has no stock.
      if (_product.stock != null) ...[
        title('Stok'),
        MField(
          label: 'Jumlah yang bisa dijual',
          placeholder: '0',
          hint: _product.stockCount > 0
              ? 'Berkurang sendiri setiap ada pesanan.'
              : 'Dengan stok 0, pelanggan belum bisa memesan.',
          controller: _stock,
          keyboardType: TextInputType.number,
          inputFormatters: wholeNumber,
          onChanged: (text) =>
              _form.updateField(stockCount: int.tryParse(text) ?? 0),
        ),
      ],
      if (!_product.isWeightKnown) ...[
        title('Pengiriman'),
        MField(
          key: _weightKey,
          label: unit == null ? 'Berat' : 'Berat per $unit',
          placeholder: '0',
          hint: 'Untuk menghitung ongkir, termasuk kemasannya.',
          error: _tried ? _product.weightProblem : null,
          controller: _weight,
          trailing: Text('gram', style: context.text.body),
          keyboardType: TextInputType.number,
          inputFormatters: wholeNumber,
          onChanged: (text) =>
              _form.updateField(weight: double.tryParse(text) ?? 0),
        ),
      ],
    ];
  }
}

/// A whole number up to 999999.
final wholeNumber = [
  FilteringTextInputFormatter.digitsOnly,
  LengthLimitingTextInputFormatter(6),
];

/// Shows 25000 as 25.000 while it is typed.
class _Thousands extends TextInputFormatter {
  static final _notDigit = RegExp(r'\D');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(_notDigit, '');
    if (digits.isEmpty) return TextEditingValue.empty;
    if (digits.length > 9) return oldValue;
    final text = int.parse(digits).toFormatThousand;
    // The cursor stays before the same digits, and never right after a dot, or a dot could not be
    // deleted past.
    var after = newValue.selection.isValid
        ? newValue.selection
              .textAfter(newValue.text)
              .replaceAll(_notDigit, '')
              .length
        : 0;
    var cursor = text.length;
    while (cursor > 0 && after > 0) {
      if (text[--cursor] != '.') after--;
    }
    if (cursor > 0 && text[cursor - 1] == '.') cursor--;
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: cursor),
    );
  }
}

class _Labelled extends StatelessWidget {
  const _Labelled({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        label,
        // As MField.
        style: context.text.bodyStrong.copyWith(
          fontSize: 13.sp,
          height: 16 / 13,
          color: context.colors.ink,
        ),
      ),
      SizedBox(height: 6.h),
      child,
    ],
  );
}

class _Choices<T> extends StatelessWidget {
  const _Choices({
    required this.values,
    required this.chosen,
    required this.name,
    required this.onChosen,
  });

  final List<T> values;
  final T? chosen;
  final String Function(T value) name;
  final ValueChanged<T> onChosen;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8.w,
    runSpacing: 8.h,
    children: [
      for (final value in values)
        MChip(
          label: name(value),
          active: value == chosen,
          onTap: () => onChosen(value),
        ),
    ],
  );
}

/// The photo as it will be shown. A tap takes or picks another.
class _Photo extends StatelessWidget {
  const _Photo({required this.state, required this.onPicked});

  final ProductDetailState state;
  final ValueChanged<File> onPicked;

  @override
  Widget build(BuildContext context) {
    final hasPhoto =
        state.imageFile != null || state.product.image.contains('http');
    final label = hasPhoto ? 'Ganti foto' : 'Tambah foto';
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: AspectRatio(
        aspectRatio: productPhotoRatio,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ImagePickerWidget(
              width: double.infinity,
              height: double.infinity,
              borderRadius: BorderRadius.circular(16.r),
              showEditBadge: false,
              currentImageFile: state.imageFile,
              currentImageUrl: state.product.image,
              onImagePicked: onPicked,
              placeholder: Container(
                color: context.colors.surfaceAlt,
                alignment: Alignment.center,
                child: Icon(
                  productIcon(state.product.type),
                  size: 56.sp,
                  color: context.colors.inkLo,
                ),
              ),
            ),
            Positioned(
              right: 12.w,
              bottom: 12.h,
              child: IgnorePointer(
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 14.w,
                    vertical: 8.h,
                  ),
                  decoration: BoxDecoration(
                    color: context.colors.surface,
                    borderRadius: BorderRadius.circular(999.r),
                    border: Border.all(color: context.colors.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.photo_camera_outlined,
                        size: 18.sp,
                        color: context.colors.inkHi,
                      ),
                      SizedBox(width: 8.w),
                      Text(label, style: context.text.bodyStrong),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Looks as an MField, but opens the list.
class _CategoryField extends StatelessWidget {
  const _CategoryField({
    required this.chosen,
    required this.categories,
    required this.onChosen,
  });

  final String chosen;
  final List<String> categories;
  final ValueChanged<String> onChosen;

  Future<void> _choose(BuildContext context) async {
    FocusScope.of(context).unfocus();
    final category = await showMSheet<String>(
      context: context,
      builder: (context) => SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const MSheetHeader(
              title: 'Kategori',
              subtitle: 'Pelanggan memakainya untuk menyaring produk.',
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(20.w, 4.h, 20.w, 24.h),
              child: _Choices(
                values: categories,
                chosen: chosen,
                name: (category) => category,
                onChosen: (category) => Navigator.pop(context, category),
              ),
            ),
          ],
        ),
      ),
    );
    if (category != null) onChosen(category);
  }

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: _Labelled(
      label: 'Kategori',
      child: InkWell(
        onTap: () => _choose(context),
        borderRadius: BorderRadius.circular(12.r),
        child: Container(
          constraints: BoxConstraints(minHeight: 48.h),
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
          decoration: BoxDecoration(
            border: Border.all(color: context.colors.fieldBorder, width: 1.5),
            borderRadius: BorderRadius.circular(12.r),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  chosen.isEmpty ? 'Pilih kategori' : chosen,
                  style: context.text.bodyLg.copyWith(
                    fontSize: 15.sp,
                    height: 22 / 15,
                    color: chosen.isEmpty
                        ? context.colors.inkLo
                        : context.colors.inkHi,
                  ),
                ),
              ),
              Icon(Icons.expand_more_rounded, color: context.colors.inkLo),
            ],
          ),
        ),
      ),
    ),
  );
}

class _DiscardSheet extends StatelessWidget {
  const _DiscardSheet();

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      const MSheetHeader(
        title: 'Buang perubahan?',
        subtitle: 'Yang belum disimpan akan hilang.',
      ),
      Padding(
        padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 20.h),
        child: Column(
          children: [
            MButton(
              label: 'Lanjut mengisi',
              full: true,
              onPressed: () => Navigator.pop(context, false),
            ),
            SizedBox(height: 8.h),
            MButton(
              label: 'Buang',
              variant: MButtonVariant.destructive,
              full: true,
              onPressed: () => Navigator.pop(context, true),
            ),
          ],
        ),
      ),
    ],
  );
}
