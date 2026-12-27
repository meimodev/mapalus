import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';

import 'product_detail_controller.dart';
import 'product_detail_state.dart';

class ProductDetailScreen extends ConsumerWidget {
  const ProductDetailScreen({super.key, this.productId});
  final String? productId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncState = ref.watch(productDetailProvider(productId));

    return ScreenWrapper(
      child: asyncState.when(
        data: (state) => _buildContent(context, ref, state),
        error: (error, _) => _buildError(context, ref, error),
        loading: () => const Center(child: MLoading()),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    WidgetRef ref,
    ProductDetailState state,
  ) {
    final controller = ref.read(productDetailProvider(productId).notifier);

    final isViewMode = state.mode == ProductDetailMode.view;
    final isAddMode = state.mode == ProductDetailMode.add;
    final title = isAddMode
        ? 'Tambah Produk'
        : (isViewMode ? 'Detail Produk' : 'Edit Produk');

    return LoadingWrapper(
      loading: state.isSaving || state.isUploadingImage,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildAppBar(context, controller, title, isViewMode, state),
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.all(BaseSize.w24),
              physics: const BouncingScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildImageSection(context, ref, state),

                  _buildSectionTitle(context, 'Informasi Dasar'),
                  Gap.h16,
                  _Field(
                    label: 'Nama Produk',
                    value: state.product.name,
                    isReadOnly: isViewMode,
                    onChanged: (val) => controller.updateField(name: val),
                  ),
                  Gap.h16,
                  _buildCategoryField(state, controller, isViewMode),
                  Gap.h16,
                  _Field(
                    label: 'Deskripsi',
                    value: state.product.description,
                    isReadOnly: isViewMode,
                    maxLines: 3,
                    onChanged: (val) =>
                        controller.updateField(description: val),
                  ),
                  Gap.h24,

                  _buildSectionTitle(context, 'Harga & Stok'),
                  Gap.h16,
                  _Field(
                    label: 'Harga (Rp)',
                    value: state.product.price > 0
                        ? _price(state.product.price, isViewMode)
                        : '',
                    isReadOnly: isViewMode,
                    keyboardType: TextInputType.number,
                    onChanged: (val) => controller.updateField(
                      price: double.tryParse(val) ?? 0,
                    ),
                  ),
                  Gap.h16,
                  _buildCustomPriceToggle(
                    context,
                    state,
                    controller,
                    isViewMode,
                  ),
                  if (state.product.customPrice) ...[
                    Gap.h16,
                    _Field(
                      label: 'Harga Minimum (Rp)',
                      value: state.product.minimumPrice > 0
                          ? _price(state.product.minimumPrice, isViewMode)
                          : '',
                      isReadOnly: isViewMode,
                      keyboardType: TextInputType.number,
                      onChanged: (val) => controller.updateField(
                        minimumPrice: double.tryParse(val) ?? 0,
                      ),
                    ),
                  ],
                  Gap.h16,
                  _Field(
                    label: 'Stok',
                    value: state.product.stockCount > 0
                        ? state.product.stockCount.toString()
                        : (isAddMode ? '' : '0'),
                    isReadOnly: isViewMode,
                    keyboardType: TextInputType.number,
                    onChanged: (val) => controller.updateField(
                      stockCount: int.tryParse(val) ?? 0,
                    ),
                  ),
                  Gap.h16,
                  _Field(
                    label: 'Berat (gram)',
                    value: state.product.weight > 0
                        ? state.product.weight.toInt().toString()
                        : '',
                    isReadOnly: isViewMode,
                    keyboardType: TextInputType.number,
                    onChanged: (val) => controller.updateField(
                      weight: double.tryParse(val) ?? 0,
                    ),
                  ),
                  Gap.h24,

                  _buildSectionTitle(context, 'Pengaturan'),
                  Gap.h16,
                  if (isViewMode) ...[
                    _ReadOnlyText(
                      label: 'Status',
                      value: state.product.status?.translate ?? '-',
                    ),
                    Gap.h16,
                    _ReadOnlyText(
                      label: 'Tipe',
                      value: state.product.type?.translate ?? '-',
                    ),
                    Gap.h16,
                    _ReadOnlyText(
                      label: 'Satuan',
                      value: state.product.unit?.translate ?? '-',
                    ),
                  ] else ...[
                    _DropdownField<ProductStatus>(
                      label: 'Status',
                      value: state.product.status ?? ProductStatus.available,
                      items: ProductStatus.values,
                      itemLabel: (v) => v.translate,
                      onChanged: (val) => controller.updateField(status: val),
                    ),
                    Gap.h16,
                    _DropdownField<ProductType>(
                      label: 'Tipe',
                      value: state.product.type ?? ProductType.food,
                      items: ProductType.values,
                      itemLabel: (v) => v.translate,
                      onChanged: (val) => controller.updateField(type: val),
                    ),
                    Gap.h16,
                    _DropdownField<ProductUnit>(
                      label: 'Satuan',
                      value: state.product.unit ?? ProductUnit.serve,
                      items: ProductUnit.values,
                      itemLabel: (v) => v.translate,
                      onChanged: (val) => controller.updateField(unit: val),
                    ),
                  ],

                  if (state.errorMessage != null) ...[
                    Gap.h16,
                    _buildErrorBanner(context, state.errorMessage!),
                  ],

                  if (!isViewMode) ...[
                    Gap.h48,
                    MButton(
                      label: 'Simpan Produk',
                      full: true,
                      size: MButtonSize.lg,
                      loading: state.isSaving,
                      onPressed: state.isSaving
                          ? null
                          : () async {
                              await controller.save();
                              final updated = ref.read(
                                productDetailProvider(productId),
                              );
                              if (updated.value?.isSaving == false &&
                                  updated.value?.errorMessage == null) {
                                if (context.mounted) {
                                  context.pop();
                                }
                              }
                            },
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAppBar(
    BuildContext context,
    ProductDetail controller,
    String title,
    bool isViewMode,
    ProductDetailState state,
  ) {
    return MAppBar(
      title: title,
      onBack: () => context.pop(),
      actions: [
        if (isViewMode)
          Padding(
            padding: EdgeInsets.only(right: BaseSize.w8),
            child: MButton(
              label: 'Edit',
              size: MButtonSize.sm,
              variant: MButtonVariant.secondary,
              onPressed: () => controller.setMode(ProductDetailMode.edit),
            ),
          ),
      ],
    );
  }

  Widget _buildImageSection(
    BuildContext context,
    WidgetRef ref,
    ProductDetailState state,
  ) {
    final isViewMode = state.mode == ProductDetailMode.view;

    if (isViewMode && !state.product.image.contains('http')) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: EdgeInsets.only(bottom: BaseSize.h24),
      child: Center(
        child: ImagePickerWidget(
          currentImageUrl: isViewMode ? state.product.image : null,
          currentImageFile: isViewMode ? null : state.imageFile,
          onImagePicked: (file) {
            ref
                .read(productDetailProvider(productId).notifier)
                .setImageFile(file);
          },
          width: BaseSize.w96,
          height: BaseSize.w96,
          enabled: !isViewMode && !state.isSaving && !state.isUploadingImage,
          showEditBadge: !isViewMode,
          placeholder: Icon(
            _typeIcon(state.product.type),
            color: context.colors.inkLo,
            size: 48,
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryField(
    ProductDetailState state,
    ProductDetail controller,
    bool isViewMode,
  ) {
    if (isViewMode) {
      return _ReadOnlyText(
        label: 'Kategori',
        value: state.product.category.isEmpty ? '-' : state.product.category,
      );
    }

    return _DropdownField<String>(
      label: 'Kategori',
      value: state.product.category,
      items: state.categories,
      itemLabel: (v) => v,
      onChanged: (val) => controller.updateField(category: val),
    );
  }

  Widget _buildCustomPriceToggle(
    BuildContext context,
    ProductDetailState state,
    ProductDetail controller,
    bool isViewMode,
  ) {
    if (isViewMode) {
      return _ReadOnlyText(
        label: 'Harga Kustom',
        value: state.product.customPrice ? 'Ya' : 'Tidak',
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Harga Kustom',
          style: context.text.small.copyWith(color: context.colors.inkLo),
        ),
        Gap.h8,
        Container(
          padding: EdgeInsets.symmetric(horizontal: BaseSize.w16),
          decoration: BoxDecoration(
            color: context.colors.surface,
            borderRadius: BorderRadius.circular(BaseSize.radiusMd),
            border: Border.all(color: context.colors.border),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  state.product.customPrice ? 'Ya' : 'Tidak',
                  style: context.text.body,
                ),
              ),
              Switch(
                value: state.product.customPrice,
                activeTrackColor: context.colors.brand,
                activeThumbColor: context.colors.canvas,
                onChanged: (val) {
                  controller.updateField(customPrice: val);
                  if (!val) {
                    controller.updateField(minimumPrice: 0);
                  }
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  IconData _typeIcon(ProductType? type) {
    switch (type) {
      case ProductType.grocery:
        return Icons.shopping_basket_rounded;
      case ProductType.laundry:
        return Icons.local_laundry_service_rounded;
      case ProductType.food:
      default:
        return Icons.fastfood_rounded;
    }
  }

  Widget _buildError(BuildContext context, WidgetRef ref, Object error) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.error_outline_rounded,
            size: 48,
            color: context.colors.danger,
          ),
          Gap.h16,
          Text(
            'Gagal memuat data',
            style: context.text.bodyMedium.copyWith(
              color: context.colors.danger,
            ),
          ),
          Gap.h8,
          Text(
            AppException.messageOf(error),
            style: context.text.small.copyWith(color: context.colors.inkLo),
            textAlign: TextAlign.center,
          ),
          Gap.h16,
          MButton(
            label: 'Coba Lagi',
            onPressed: () => ref.invalidate(productDetailProvider(productId)),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorBanner(BuildContext context, String message) {
    return Container(
      padding: EdgeInsets.all(BaseSize.w12),
      decoration: BoxDecoration(
        color: context.colors.danger.withAlpha(30),
        borderRadius: BorderRadius.circular(BaseSize.radiusSm),
      ),
      child: Row(
        children: [
          Icon(
            Icons.error_outline_rounded,
            color: context.colors.danger,
            size: 18,
          ),
          Gap.w8,
          Expanded(
            child: Text(
              message,
              style: context.text.small.copyWith(color: context.colors.danger),
            ),
          ),
        ],
      ),
    );
  }

  String _price(double price, bool isViewMode) =>
      isViewMode ? price.toFormatThousand : price.toInt().toString();

  Widget _buildSectionTitle(BuildContext context, String title) {
    return Text(
      title,
      style: context.text.bodyMedium.w600.copyWith(color: context.colors.brand),
    );
  }
}

class _Field extends StatefulWidget {
  const _Field({
    required this.label,
    required this.value,
    required this.isReadOnly,
    this.maxLines = 1,
    this.keyboardType,
    this.onChanged,
  });

  final String label;
  final String value;
  final bool isReadOnly;
  final int maxLines;
  final TextInputType? keyboardType;
  final ValueChanged<String>? onChanged;

  @override
  State<_Field> createState() => _FieldState();
}

class _FieldState extends State<_Field> {
  late final TextEditingController _ctrl = TextEditingController(
    text: widget.value,
  );

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isReadOnly) {
      return _ReadOnlyText(
        label: widget.label,
        value: widget.value.isEmpty ? '-' : widget.value,
      );
    }

    return MField(
      label: widget.label,
      controller: _ctrl,
      keyboardType: widget.keyboardType,
      // "25.000" would be read as 25.
      inputFormatters: widget.keyboardType == TextInputType.number
          ? [FilteringTextInputFormatter.digitsOnly]
          : null,
      multiline: widget.maxLines > 1,
      maxLines: widget.maxLines > 1 ? widget.maxLines : null,
      onChanged: widget.onChanged,
    );
  }
}

class _DropdownField<T> extends StatelessWidget {
  const _DropdownField({
    required this.label,
    required this.value,
    required this.items,
    required this.itemLabel,
    this.onChanged,
  });

  final String label;
  final T value;
  final List<T> items;
  final String Function(T) itemLabel;
  final ValueChanged<T?>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: context.text.small.copyWith(color: context.colors.inkLo),
        ),
        Gap.h8,
        Container(
          padding: EdgeInsets.symmetric(horizontal: BaseSize.w16),
          decoration: BoxDecoration(
            color: context.colors.surface,
            borderRadius: BorderRadius.circular(BaseSize.radiusMd),
            border: Border.all(color: context.colors.border),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<T>(
              value: items.contains(value) ? value : null,
              isExpanded: true,
              dropdownColor: context.colors.surface,
              icon: Icon(
                Icons.expand_more_rounded,
                color: context.colors.inkLo,
              ),
              items: items.map((T item) {
                return DropdownMenuItem<T>(
                  value: item,
                  child: Text(itemLabel(item), style: context.text.body),
                );
              }).toList(),
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }
}

class _ReadOnlyText extends StatelessWidget {
  const _ReadOnlyText({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: context.text.small.copyWith(color: context.colors.inkLo),
        ),
        Gap.h4,
        Text(value, style: context.text.bodyMedium),
      ],
    );
  }
}
