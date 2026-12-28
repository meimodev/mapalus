import 'dart:io';

import 'package:mapalus_flutter_commons/models/models.dart';
import 'package:mapalus_flutter_commons/services/services.dart';
import 'package:mapalus_flutter_commons/shared/app_exception.dart';

class ProductRepo {
  ProductRepo(this._db, this._storage);

  final SupabaseService _db;
  final OnlineStorageService _storage;

  Future<Product?> readProduct(String productId) async {
    final row = await _db.selectById('products', productId);
    return row == null ? null : Product.fromJson(row);
  }

  Future<List<Product>> readProducts(GetProductRequest req) async {
    final rows = await _db.select(
      'products',
      equals: {
        if (req.productId.isNotEmpty) 'id': req.productId,
        if (req.partnerId.isNotEmpty) 'partner_id': req.partnerId,
      },
      limit: req.limit,
    );
    return rows.map(Product.fromJson).toList();
  }

  Stream<List<Product>> readProductsStream(GetProductRequest req) => _db.watch(
    'products',
    () => readProducts(req),
    where: req.partnerId.isEmpty ? null : ('partner_id', req.partnerId),
  );

  /// The stock is only written with [seenStock], the number it was changed from: see [setStock].
  Future<Product> updateProduct(Product product, {int? seenStock}) {
    final values = _editable(product);
    if (seenStock == null) values.remove('stock_count');
    return _update(product.id, values, seenStock);
  }

  /// Changes only the stock, and only while it is still what [seen] says: an order may have lowered
  /// it since, and writing over that would sell the same portion twice. Otherwise nothing is saved,
  /// and `stock_changed` tells the new stock.
  Future<Product> setStock(Product seen, int stockCount) =>
      _update(seen.id, {'stock_count': stockCount}, seen.stockCount);

  Future<Product> _update(String id, DbRow values, int? seenStock) async {
    try {
      return Product.fromJson(
        await _db.update(
          'products',
          id,
          values,
          when: {'stock_count': ?seenStock},
        ),
      );
    } on AppException catch (e) {
      if (e.code != 'not_found' || seenStock == null) rethrow;
      final now = await readProduct(id);
      if (now == null || now.stockCount == seenStock) rethrow;
      throw AppException('stock_changed', detail: '${now.stockCount}');
    }
  }

  /// The caller makes the id once and keeps it when trying again, so a retry cannot add it twice.
  Future<Product> createProduct(Product product, String partnerId) async =>
      Product.fromJson(
        await _db.create(
          'products',
          product.id,
          _editable(product),
          fixed: {'partner_id': partnerId},
        ),
      );

  Future<void> deleteProduct(String productId) =>
      _db.delete('products', productId);

  Map<String, dynamic> _editable(Product product) {
    final json = product.toJson();
    return {
      for (final column in const [
        'name',
        'description',
        'image',
        'category',
        'price',
        'minimum_price',
        'custom_price',
        'weight',
        'type',
        'unit',
        'stock_count',
      ])
        column: json[column],
      'status': ?json['status'],
    };
  }

  Future<List<String>> getCategories() async =>
      (await _db.config('categories') as List? ?? const []).cast<String>();

  /// Returns the URL to save as [Product.image].
  Future<String> uploadProductImage(
    File image, {
    required String partnerId,
    required String productId,
  }) => _storage.uploadImage(
    image,
    bucket: 'products',
    partnerId: partnerId,
    name: productId,
  );

  Future<bool> deleteProductImage({
    required String partnerId,
    required String productId,
  }) => _storage.deleteImage(
    bucket: 'products',
    partnerId: partnerId,
    name: productId,
  );
}
