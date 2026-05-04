import 'dart:io';

import 'package:mapalus_flutter_commons/models/models.dart';
import 'package:mapalus_flutter_commons/services/services.dart';
import 'package:uuid/uuid.dart';

class ProductRepo {
  final FirestoreService firestore;
  final OnlineStorageService onlineStorage;
  final ScopedLogger _log;

  ProductRepo({
    required this.firestore,
    required this.onlineStorage,
    required ScopedLogger logger,
  }) : _log = logger;

  /// currently using on device search, change later to backend search
  Future<List<Product>> searchProduct(
    List<Product> allProducts,
    String searchText,
  ) {
    return Future.value(
      allProducts
          .where(
            (element) => searchText.isEmpty
                ? true
                : element.name.toLowerCase().contains(searchText.toLowerCase()),
          )
          .toList(),
    );
  }

  Future<Product?> readProduct(String productId) async {
    final result = await firestore.getProducts(
      GetProductRequest(productId: productId),
    );
    if (result.isEmpty) return null;

    return Product.fromJson(result.first);
  }

  Future<List<Product>> readProducts(GetProductRequest req) async {
    final result = await firestore.getProducts(req);
    return result.map(Product.fromJson).toList();
  }

  Stream<List<Product>> readProductsStream(GetProductRequest req) {
    final products = firestore.exposeProducts(req);
    return products.map((event) => event.map(Product.fromJson).toList());
  }

  Future<Product> updateProduct(Product product) async {
    _log.info('updateProduct', product.id);
    try {
      final res = await firestore.createOrUpdateProduct(
        product.toJson(),
        product.id,
      );
      if (res == null) return product;
      return Product.fromJson(res);
    } catch (e, st) {
      _log.error('updateProduct', detail: product.id, error: e, stackTrace: st);
      rethrow;
    }
  }

  Future<Product> createProduct(Product product, String partnerId) async {
    final alteredProduct = product.copyWith(
      id: const Uuid().v4(),
      partnerId: partnerId,
    );
    _log.info('createProduct', alteredProduct.id);
    try {
      final res = await firestore.createOrUpdateProduct(
        alteredProduct.toJson(),
        alteredProduct.id,
      );
      if (res == null) return alteredProduct;
      return Product.fromJson(res);
    } catch (e, st) {
      _log.error(
        'createProduct',
        detail: alteredProduct.id,
        error: e,
        stackTrace: st,
      );
      rethrow;
    }
  }

  Future<void> deleteProduct(String productId) async {
    _log.info('deleteProduct', productId);
    try {
      await firestore.deleteProduct(productId);
    } catch (e, st) {
      _log.error('deleteProduct', detail: productId, error: e, stackTrace: st);
      rethrow;
    }
  }

  Future<List<String>> getCategories() async {
    final result = await firestore.getProductCategories();
    return result;
  }

  Future<String?> uploadProductImage(File image, String productId) async {
    return await onlineStorage.uploadImage(image, "products", productId);
  }

  Future<bool> deleteProductImage(String productId) async {
    return await onlineStorage.deleteImage("products", productId);
  }
}
