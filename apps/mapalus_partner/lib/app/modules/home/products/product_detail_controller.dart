import 'dart:io';

import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_partner/app/modules/home/products/product_detail_state.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'product_detail_controller.g.dart';

@riverpod
class ProductDetail extends _$ProductDetail {
  @override
  Future<ProductDetailState> build(String? productId) async {
    final partnerId = ref.watch(localStorageServiceProvider).readPartner()?.id;
    if (partnerId == null) {
      throw StateError('Partner tidak ditemukan. Silakan login kembali.');
    }

    final repo = ref.watch(productRepoProvider);
    final categories = await repo.getCategories();

    if (productId == null) {
      return ProductDetailState(
        mode: ProductDetailMode.add,
        categories: categories,
      );
    }

    final product = await repo.readProduct(productId);
    if (product == null) {
      throw StateError('Produk tidak ditemukan.');
    }

    return ProductDetailState(
      product: product,
      mode: ProductDetailMode.view,
      categories: categories,
    );
  }

  void setMode(ProductDetailMode mode) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(current.copyWith(mode: mode, errorMessage: null));
  }

  void setImageFile(File? file) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(current.copyWith(imageFile: file, errorMessage: null));
  }

  void updateField({
    String? name,
    String? description,
    double? price,
    int? stockCount,
    String? category,
    ProductStatus? status,
    ProductType? type,
    ProductUnit? unit,
    bool? customPrice,
    double? minimumPrice,
    double? weight,
  }) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(
      current.copyWith(
        product: current.product.copyWith(
          name: name ?? current.product.name,
          description: description ?? current.product.description,
          price: price ?? current.product.price,
          stockCount: stockCount ?? current.product.stockCount,
          category: category ?? current.product.category,
          status: status ?? current.product.status,
          type: type ?? current.product.type,
          unit: unit ?? current.product.unit,
          customPrice: customPrice ?? current.product.customPrice,
          minimumPrice: minimumPrice ?? current.product.minimumPrice,
          weight: weight ?? current.product.weight,
        ),
        errorMessage: null,
      ),
    );
  }

  Future<void> save() async {
    final current = state.value;
    if (current == null) return;

    if (current.product.name.isEmpty) {
      state = AsyncData(
        current.copyWith(errorMessage: 'Nama produk tidak boleh kosong'),
      );
      return;
    }

    state = AsyncData(current.copyWith(isSaving: true, errorMessage: null));

    try {
      final repo = ref.read(productRepoProvider);
      final partnerId =
          ref.read(localStorageServiceProvider).readPartner()?.id ?? '';

      final imageFile = current.imageFile;

      Product savedProduct;
      if (current.mode == ProductDetailMode.add) {
        savedProduct = await repo.createProduct(current.product, partnerId);
      } else {
        savedProduct = await repo.updateProduct(current.product);
      }

      if (imageFile != null) {
        if (current.mode == ProductDetailMode.edit &&
            savedProduct.image.isNotEmpty) {
          try {
            await repo.deleteProductImage(savedProduct.id);
          } catch (_) {}
        }

        final uploadedUrl = await repo.uploadProductImage(
          imageFile,
          savedProduct.id,
        );
        if (uploadedUrl != null) {
          final updatedWithImage = savedProduct.copyWith(image: uploadedUrl);
          savedProduct = await repo.updateProduct(updatedWithImage);
        }
      }

      state = AsyncData(
        current.copyWith(
          product: savedProduct,
          mode: ProductDetailMode.view,
          isSaving: false,
          imageFile: null,
        ),
      );
    } catch (e) {
      state = AsyncData(
        current.copyWith(isSaving: false, errorMessage: e.toString()),
      );
    }
  }
}
