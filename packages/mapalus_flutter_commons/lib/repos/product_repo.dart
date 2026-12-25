import 'dart:io';

import 'package:mapalus_flutter_commons/models/models.dart';
import 'package:mapalus_flutter_commons/services/services.dart';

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

  /// Orders lower the stock meanwhile, so it is only written when [setStock] says it was changed here.
  Future<Product> updateProduct(
    Product product, {
    bool setStock = false,
  }) async {
    final values = _editable(product);
    if (!setStock) values.remove('stock_count');
    return Product.fromJson(await _db.update('products', product.id, values));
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
