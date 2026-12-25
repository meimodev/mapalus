import 'dart:io';

import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_partner/app/modules/home/products/product_detail_state.dart';
import 'package:mapalus_partner/app/modules/mode_gate/mode_gate_screen.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:uuid/uuid.dart';

part 'product_detail_controller.g.dart';

@riverpod
class ProductDetail extends _$ProductDetail {
  var _stockEdited = false;

  @override
  Future<ProductDetailState> build(String? productId) async {
    final repo = ref.watch(productRepoProvider);
    final categories = await repo.getCategories();

    if (productId == null) {
      final laundry = ref.read(partnerModeProvider) == PartnerMode.laundry;
      return ProductDetailState(
        product: Product(
          // Made once per form, so saving again cannot add the product twice.
          id: const Uuid().v4(),
          status: ProductStatus.available,
          type: laundry ? ProductType.laundry : ProductType.food,
          unit: laundry ? ProductUnit.kilogram : ProductUnit.serve,
          // Laundry is ordered per kg, and ongkir counts the weight in grams.
          weight: laundry ? 1000 : 0,
        ),
        mode: ProductDetailMode.add,
        categories: categories,
      );
    }

    final product = await repo.readProduct(productId);
    if (product == null) throw const AppException('not_found');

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
    if (stockCount != null) _stockEdited = true;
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

    final partnerId = ref.read(currentUserProvider)?.partnerId;
    if (partnerId == null) return;
    final repo = ref.read(productRepoProvider);

    // What is saved so far, so that trying again after a failed image goes on from there.
    var saving = current.copyWith(isSaving: true, errorMessage: null);
    state = AsyncData(saving);

    try {
      final saved = current.mode == ProductDetailMode.add
          ? await repo.createProduct(current.product, partnerId)
          : await repo.updateProduct(current.product, setStock: _stockEdited);
      _stockEdited = false;
      saving = saving.copyWith(product: saved, mode: ProductDetailMode.edit);

      if (current.imageFile case final image?) {
        final url = await repo.uploadProductImage(
          image,
          partnerId: partnerId,
          productId: saved.id,
        );
        saving = saving.copyWith(
          product: await repo.updateProduct(saved.copyWith(image: url)),
          imageFile: null,
        );
      }
      saving = saving.copyWith(mode: ProductDetailMode.view);
    } catch (e) {
      saving = saving.copyWith(errorMessage: AppException.messageOf(e));
    }
    if (ref.mounted) state = AsyncData(saving.copyWith(isSaving: false));
  }
}
