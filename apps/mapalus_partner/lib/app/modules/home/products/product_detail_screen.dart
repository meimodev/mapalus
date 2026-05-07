import 'package:flutter/material.dart';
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
        loading: () => const Center(
          child: CircularProgressIndicator(color: BaseColor.accent),
        ),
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

                  _buildSectionTitle('Informasi Dasar'),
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

                  _buildSectionTitle('Harga & Stok'),
                  Gap.h16,
                  _Field(
                    label: 'Harga (Rp)',
                    value: state.product.price > 0
                        ? state.product.price.toInt().toString()
                        : '',
                    isReadOnly: isViewMode,
                    keyboardType: TextInputType.number,
                    onChanged: (val) => controller.updateField(
                      price: double.tryParse(val) ?? 0,
                    ),
                  ),
                  Gap.h16,
                  _buildCustomPriceToggle(state, controller, isViewMode),
                  if (state.product.customPrice) ...[
                    Gap.h16,
                    _Field(
                      label: 'Harga Minimum (Rp)',
                      value: state.product.minimumPrice > 0
                          ? state.product.minimumPrice.toInt().toString()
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

                  _buildSectionTitle('Pengaturan'),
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
                    _buildErrorBanner(state.errorMessage!),
                  ],

                  if (!isViewMode) ...[
                    Gap.h48,
                    ButtonWidget(
                      text: 'Simpan Produk',
                      enable: !state.isSaving,
                      onPressed: () async {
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
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: BaseSize.w24,
        vertical: BaseSize.h16,
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => context.pop(),
            child: const Icon(
              Icons.arrow_back_rounded,
              color: BaseColor.foreground,
            ),
          ),
          Gap.w16,
          Expanded(child: Text(title, style: BaseTypography.heading)),
          if (isViewMode)
            GestureDetector(
              onTap: () => controller.setMode(ProductDetailMode.edit),
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: BaseSize.w12,
                  vertical: BaseSize.h8,
                ),
                decoration: BoxDecoration(
                  color: BaseColor.accent.withAlpha(30),
                  borderRadius: BorderRadius.circular(BaseSize.radiusSm),
                ),
                child: Text('Edit', style: BaseTypography.bodyMedium.toAccent),
              ),
            ),
        ],
      ),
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
            color: BaseColor.muted,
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
        Text('Harga Kustom', style: BaseTypography.small.toMuted),
        Gap.h8,
        Container(
          padding: EdgeInsets.symmetric(horizontal: BaseSize.w16),
          decoration: BoxDecoration(
            color: BaseColor.surface,
            borderRadius: BorderRadius.circular(BaseSize.radiusMd),
            border: Border.all(color: BaseColor.border),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  state.product.customPrice ? 'Ya' : 'Tidak',
                  style: BaseTypography.body,
                ),
              ),
              Switch(
                value: state.product.customPrice,
                activeTrackColor: BaseColor.accent,
                activeThumbColor: BaseColor.background,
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
          const Icon(
            Icons.error_outline_rounded,
            size: 48,
            color: BaseColor.danger,
          ),
          Gap.h16,
          Text(
            'Gagal memuat data',
            style: BaseTypography.bodyMedium.copyWith(color: BaseColor.danger),
          ),
          Gap.h8,
          Text(
            error.toString(),
            style: BaseTypography.small.toMuted,
            textAlign: TextAlign.center,
          ),
          Gap.h16,
          ButtonWidget(
            text: 'Coba Lagi',
            onPressed: () => ref.invalidate(productDetailProvider(productId)),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorBanner(String message) {
    return Container(
      padding: EdgeInsets.all(BaseSize.w12),
      decoration: BoxDecoration(
        color: BaseColor.danger.withAlpha(30),
        borderRadius: BorderRadius.circular(BaseSize.radiusSm),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: BaseColor.danger,
            size: 18,
          ),
          Gap.w8,
          Expanded(child: Text(message, style: BaseTypography.small.toDanger)),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(title, style: BaseTypography.bodyMedium.bold.toAccent);
  }
}

class _Field extends StatelessWidget {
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
  Widget build(BuildContext context) {
    if (isReadOnly) {
      return _ReadOnlyText(label: label, value: value.isEmpty ? '-' : value);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: BaseTypography.small.toMuted),
        Gap.h8,
        TextFormField(
          initialValue: value,
          maxLines: maxLines,
          keyboardType: keyboardType,
          onChanged: onChanged,
          style: BaseTypography.body,
          decoration: InputDecoration(
            filled: true,
            fillColor: BaseColor.surface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(BaseSize.radiusMd),
              borderSide: const BorderSide(color: BaseColor.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(BaseSize.radiusMd),
              borderSide: const BorderSide(color: BaseColor.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(BaseSize.radiusMd),
              borderSide: const BorderSide(color: BaseColor.accent),
            ),
            contentPadding: EdgeInsets.symmetric(
              horizontal: BaseSize.w16,
              vertical: BaseSize.h12,
            ),
          ),
        ),
      ],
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
        Text(label, style: BaseTypography.small.toMuted),
        Gap.h8,
        Container(
          padding: EdgeInsets.symmetric(horizontal: BaseSize.w16),
          decoration: BoxDecoration(
            color: BaseColor.surface,
            borderRadius: BorderRadius.circular(BaseSize.radiusMd),
            border: Border.all(color: BaseColor.border),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<T>(
              value: items.contains(value) ? value : null,
              isExpanded: true,
              dropdownColor: BaseColor.surface,
              icon: const Icon(
                Icons.expand_more_rounded,
                color: BaseColor.muted,
              ),
              items: items.map((T item) {
                return DropdownMenuItem<T>(
                  value: item,
                  child: Text(itemLabel(item), style: BaseTypography.body),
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
        Text(label, style: BaseTypography.small.toMuted),
        Gap.h4,
        Text(value, style: BaseTypography.bodyMedium),
      ],
    );
  }
}
