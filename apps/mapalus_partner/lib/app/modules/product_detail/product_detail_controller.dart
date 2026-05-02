import 'dart:developer';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:mapalus_flutter_commons/models/models.dart';
import 'package:mapalus_flutter_commons/providers.dart';
import 'package:mapalus_flutter_commons/repos/repos.dart';
import 'package:mapalus_flutter_commons/shared/shared.dart';
import 'package:mapalus_partner/app/modules/product_detail/product_detail_state.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:uuid/uuid.dart';

part 'product_detail_controller.g.dart';

@riverpod
class ProductDetailController extends _$ProductDetailController {
  List<String> availableCategories = [];

  @override
  Future<ProductDetailState> build(bool adding, [Product? product]) async {
    Product p;
    if (!adding && product != null) {
      p = product;
    } else {
      p = Product(id: const Uuid().v4());
    }

    fetchCategories();

    return ProductDetailState(
      product: p,
      adding: adding,
      loading: false,
    );
  }

  void fetchCategories() async {
    final productRepo = ref.read(productRepoProvider);
    final res = await productRepo.getCategories();
    availableCategories = res;
  }

  void onPressedAvailableCheckbox() {
    state = AsyncData(state.requireValue.copyWith(isAvailable: !state.requireValue.isAvailable));
  }

  void onPressedCustomPriceCheckbox() {
    state = AsyncData(state.requireValue.copyWith(isCustomPrice: !state.requireValue.isCustomPrice));
  }

  void onChangedImage(File image) {
    state = AsyncData(state.requireValue.copyWith(product: state.requireValue.product!.copyWith(image: image.path)));
  }

  Future<void> onPressedSaveButton({
    required void Function(bool adding) onSuccess,
    required VoidCallback onNotValid,
  }) async {
    final productRepo = ref.read(productRepoProvider);
    final partnerRepo = ref.read(partnerRepoProvider);

    state = AsyncData(state.requireValue.copyWith(loading: true));
    clearErrors();

    await Future.delayed(const Duration(milliseconds: 400));

    final errorTextImage = Validator(
      value: state.requireValue.product?.image ?? "",
      name: "Gambar",
    ).notEmptyOrZero().validate();

    final errorTextType = Validator(
      value: state.requireValue.product?.type?.name ?? "",
      name: "Tipe",
    ).notEmptyOrZero().validate();

    final errorTextName = Validator(
      value: state.requireValue.product?.name ?? "",
      name: "Nama",
    ).notEmptyOrZero().notMoreThan(40).validate();

    final errorTextDescription = Validator(
      value: state.requireValue.product?.description ?? "",
      name: "Deskripsi",
    ).validate();

    final errorTextPrice = Validator(
      value: state.requireValue.product?.price.toString() ?? "",
      name: "Harga",
    ).notEmptyOrZero().validate();

    final errorTextUnit = Validator(
      value: state.requireValue.product?.unit?.name ?? "",
      name: "Unit",
    ).notEmptyOrZero().validate();

    final errorTextWeight = Validator(
      value: state.requireValue.product?.weight.toString() ?? "",
      name: "Berat",
    ).notEmptyOrZero().validate();

    final errorTextCategory = Validator(
      value: state.requireValue.product?.category ?? "",
      name: "Kategori",
    ).notEmptyOrZero().validate();

    final errorTextStatus = Validator(
      value: state.requireValue.product?.status?.name ?? "",
      name: "Status",
    ).notEmptyOrZero().validate();

    final error = Validator.errorCount != 0;

    state = AsyncData(state.requireValue.copyWith(
      errorTextImage: errorTextImage,
      errorTextType: errorTextType,
      errorTextName: errorTextName,
      errorTextDescription: errorTextDescription,
      errorTextPrice: errorTextPrice,
      errorTextUnit: errorTextUnit,
      errorTextWeight: errorTextWeight,
      errorTextCategory: errorTextCategory,
      errorTextStatus: errorTextStatus,
    ));

    if (error) {
      onNotValid();
      state = AsyncData(state.requireValue.copyWith(loading: false));
      return;
    }

    var product = state.requireValue.product!;

    if (state.requireValue.adding) {
      final partner = await partnerRepo.getCurrentPartner();
      product = await productRepo.createProduct(product, partner!.id);
      product = product.copyWith(image: await uploadProductImage(productRepo));
      log("product just added ${product.toString()}");
    } else {
      final imageUrl = product.image.contains("http");
      if (!imageUrl) {
        product = product.copyWith(image: await uploadProductImage(productRepo));
      }
      await productRepo.updateProduct(product);
    }

    state = AsyncData(state.requireValue.copyWith(product: product, loading: false));
    onSuccess(state.requireValue.adding);
  }

  Future<String> uploadProductImage(ProductRepo productRepo) async {
    final imageUrl = await productRepo.uploadProductImage(
      File(state.requireValue.product!.image),
      state.requireValue.product!.id,
    );
    if (imageUrl == null) {
      log('Failed to upload product image');
    }
    return imageUrl ?? "";
  }

  void clearErrors() {
    Validator.resetErrorCounter();

    state = AsyncData(state.requireValue.copyWith(
      errorTextType: '',
      errorTextName: '',
      errorTextImage: '',
      errorTextDescription: '',
      errorTextPrice: '',
      errorTextUnit: '',
      errorTextWeight: '',
      errorTextCategory: '',
      errorTextStatus: '',
    ));
  }

  void onPressedDelete() async {
    final productRepo = ref.read(productRepoProvider);

    state = AsyncData(state.requireValue.copyWith(loading: true));
    await productRepo.deleteProduct(state.requireValue.product!.id);
    await productRepo.deleteProductImage(state.requireValue.product!.id);
    state = AsyncData(state.requireValue.copyWith(loading: false));
  }

  void onChangedName(String value) {
    state = AsyncData(state.requireValue.copyWith(product: state.requireValue.product!.copyWith(name: value)));
  }

  void onChangedDescription(String value) {
    state = AsyncData(state.requireValue.copyWith(product: state.requireValue.product!.copyWith(description: value)));
  }

  void onChangedPrice(String value) {
    state = AsyncData(state.requireValue.copyWith(
      product: state.requireValue.product!.copyWith(price: double.tryParse(value) ?? 0),
    ));
  }

  void onChangedUnit(ProductUnit value) {
    state = AsyncData(state.requireValue.copyWith(product: state.requireValue.product!.copyWith(unit: value)));
  }

  void onChangedWeight(String value) {
    state = AsyncData(state.requireValue.copyWith(
      product: state.requireValue.product!.copyWith(weight: double.tryParse(value) ?? 0),
    ));
  }

  void onChangedCategory(String value) {
    state = AsyncData(state.requireValue.copyWith(product: state.requireValue.product!.copyWith(category: value)));
  }

  void onChangedMinimumPrice(String value) {
    state = AsyncData(state.requireValue.copyWith(
      product:
          state.requireValue.product!.copyWith(minimumPrice: double.tryParse(value) ?? 0),
    ));
  }

  void onChangedType(ProductType value) {
    state = AsyncData(state.requireValue.copyWith(product: state.requireValue.product!.copyWith(type: value)));
  }

  void onChangedCustomPrice(bool value) {
    state = AsyncData(state.requireValue.copyWith(product: state.requireValue.product!.copyWith(customPrice: value)));
  }

  void onChangedStatus(ProductStatus value) {
    state = AsyncData(state.requireValue.copyWith(product: state.requireValue.product!.copyWith(status: value)));
  }
}
