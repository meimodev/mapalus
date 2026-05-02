import 'dart:async';

import 'package:mapalus_flutter_commons/models/models.dart';
import 'package:mapalus_flutter_commons/providers.dart';
import 'package:mapalus_partner/app/modules/home/products/products_state.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'products_controller.g.dart';

@riverpod
class HomeProductsController extends _$HomeProductsController {
  StreamSubscription<List<Product>>? _subscription;

  @override
  Future<HomeProductsState> build() async {
    listenToProducts();
    return const HomeProductsState();
  }

  void listenToProducts() async {
    final productRepo = ref.read(productRepoProvider);
    final partnerRepo = ref.read(partnerRepoProvider);

    final partner = await partnerRepo.getCurrentPartner();

    await _subscription?.cancel();
    final streamProduct = productRepo.readProductsStream(
      GetProductRequest(partnerId: partner!.id),
    );

    _subscription = streamProduct.listen((event) {
      state = AsyncData(
        state.requireValue.copyWith(
          loading: true,
          products: event,
          tempSearchProduct: List.of(event),
        ),
      );
    });

    ref.onDispose(() => _subscription?.cancel());
  }

  void onChangedSearchText(String value) async {
    final productRepo = ref.read(productRepoProvider);

    state = AsyncData(state.requireValue.copyWith(loading: true));
    final products = await productRepo.searchProduct(
      state.requireValue.tempSearchProduct,
      value,
    );
    state = AsyncData(
      state.requireValue.copyWith(products: products, loading: false),
    );
  }

  void addProduct(Product product) async {
    final productRepo = ref.read(productRepoProvider);
    final partnerRepo = ref.read(partnerRepoProvider);

    final partner = await partnerRepo.getCurrentPartner();
    await productRepo.createProduct(product, partner!.id);
  }
}
