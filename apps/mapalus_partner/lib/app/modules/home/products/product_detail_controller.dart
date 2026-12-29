import 'dart:io';

import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:mapalus_partner/app/modules/home/products/product_detail_state.dart';
import 'package:mapalus_partner/app/modules/mode_gate/mode_gate_screen.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:uuid/uuid.dart';

part 'product_detail_controller.g.dart';

/// What still has to be filled in before a product can be saved, or null.
extension ProductProblems on Product {
  String? get nameProblem => name.trim().isEmpty ? 'Isi nama produk.' : null;
  String? get priceProblem => price > 0 ? null : 'Isi harga produk.';

  /// An order that weighs nothing has no ongkir, so the courier would earn nothing.
  String? get weightProblem => weight > 0 ? null : 'Isi berat produk.';

  /// A kilogram weighs 1000 g, so there is nothing to ask or tell.
  bool get isWeightKnown => unit == ProductUnit.kilogram && weight == 1000;
}

@riverpod
class ProductDetail extends _$ProductDetail {
  /// As it is in the database, or as an empty form.
  late Product _saved;

  bool get isChanged =>
      state.value?.product != _saved || state.value?.imageFile != null;

  @override
  Future<ProductDetailState> build(String? productId) async {
    final repo = ref.watch(productRepoProvider);
    final categories = await repo.getCategories();

    if (productId == null) {
      final laundry = ref.read(partnerModeProvider) == PartnerMode.laundry;
      _saved = Product(
        // Made once per form, so saving again cannot add the product twice.
        id: const Uuid().v4(),
        status: ProductStatus.available,
        type: laundry ? ProductType.laundry : ProductType.food,
        unit: laundry ? ProductUnit.kilogram : ProductUnit.serve,
        // Laundry is ordered per kg, and ongkir counts the weight in grams.
        weight: laundry ? 1000 : 0,
      );
      return ProductDetailState(
        product: _saved,
        mode: ProductDetailMode.add,
        categories: categories,
      );
    }

    final product = await repo.readProduct(productId);
    if (product == null) throw const AppException('not_found');
    _saved = product;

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

  /// Back from the form to the product as it was.
  void discard() {
    state = AsyncData(
      state.requireValue.copyWith(
        product: _saved,
        imageFile: null,
        mode: ProductDetailMode.view,
        errorMessage: null,
      ),
    );
  }

  Future<void> setAvailable(bool available) async {
    final saved = await ref
        .read(productRepoProvider)
        .updateProduct(
          _saved.copyWith(
            status: available
                ? ProductStatus.available
                : ProductStatus.unavailable,
          ),
        );
    _apply((product) => product.copyWith(status: saved.status));
  }

  /// Fails with `stock_changed` when an order changed it meanwhile, and then shows the new stock.
  Future<void> setStock(int stockCount) async {
    void show(int stock) =>
        _apply((product) => product.copyWith(stockCount: stock));
    try {
      final repo = ref.read(productRepoProvider);
      show((await repo.setStock(_saved, stockCount)).stockCount);
    } on AppException catch (e) {
      if (_changedStock(e) case final stock?) show(stock);
      rethrow;
    }
  }

  static int? _changedStock(Object error) => switch (error) {
    AppException(code: 'stock_changed', :final detail?) => int.parse(detail),
    _ => null,
  };

  /// Shows one saved field, leaving the others, as the form may have been opened meanwhile.
  void _apply(Product Function(Product product) change) {
    if (!ref.mounted) return;
    _saved = change(_saved);
    final current = state.requireValue;
    state = AsyncData(current.copyWith(product: change(current.product)));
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

  /// Whether it was saved. If not, the state says why.
  Future<bool> save() async {
    final current = state.value;
    if (current == null) return false;

    final product = current.product;
    if (product.nameProblem ?? product.priceProblem ?? product.weightProblem
        case final problem?) {
      state = AsyncData(current.copyWith(errorMessage: problem));
      return false;
    }

    final partnerId = ref.read(currentUserProvider)?.partnerId;
    if (partnerId == null) return false;
    final repo = ref.read(productRepoProvider);

    // What is saved so far, so that trying again after a failed image goes on from there.
    var saving = current.copyWith(isSaving: true, errorMessage: null);
    state = AsyncData(saving);

    try {
      final saved = current.mode == ProductDetailMode.add
          ? await repo.createProduct(current.product, partnerId)
          : await repo.updateProduct(
              product,
              seenStock: product.stockCount == _saved.stockCount
                  ? null
                  : _saved.stockCount,
            );
      _saved = saved;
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
        _saved = saving.product;
      }
      saving = saving.copyWith(mode: ProductDetailMode.view);
    } catch (e) {
      // The typed stock stays, and saving again is then a choice made knowing the new one.
      if (_changedStock(e) case final stock?) {
        _saved = _saved.copyWith(stockCount: stock);
      }
      saving = saving.copyWith(errorMessage: AppException.messageOf(e));
    }
    if (ref.mounted) state = AsyncData(saving.copyWith(isSaving: false));
    return saving.errorMessage == null;
  }
}
