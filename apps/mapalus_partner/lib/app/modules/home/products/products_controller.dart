import 'dart:async';

import 'package:mapalus_flutter_commons/mapalus_flutter_commons.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'products_controller.g.dart';

@riverpod
class Products extends _$Products {
  String _searchText = '';
  List<Product> _allProducts = [];
  StreamSubscription<List<Product>>? _sub;

  @override
  Future<List<Product>> build() async {
    final partnerId = ref.watch(localStorageServiceProvider).readPartner()?.id;
    if (partnerId == null) return [];

    ref.onDispose(() {
      _sub?.cancel();
    });

    final repo = ref.watch(productRepoProvider);
    _sub = repo
        .readProductsStream(GetProductRequest(partnerId: partnerId))
        .listen((products) {
          _allProducts = products;
          _applySearch();
        });

    return [];
  }

  void search(String text) {
    _searchText = text;
    _applySearch();
  }

  void _applySearch() {
    final filtered = _searchText.isEmpty
        ? _allProducts
        : _allProducts
              .where(
                (p) => p.name.toLowerCase().contains(_searchText.toLowerCase()),
              )
              .toList();
    state = AsyncData(filtered);
  }
}
