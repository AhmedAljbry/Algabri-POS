import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../core/constants/app_constants.dart';
import '../../core/models/product_model.dart';
import '../local/database.dart';
import '../local/daos/product_dao.dart';
import '../local/daos/sync_dao.dart';

class ProductRepository {
  final ProductDao _productDao;
  final SyncDao _syncDao;

  ProductRepository(AppDatabase db)
      : _productDao = db.productDao,
        _syncDao = db.syncDao;

  Stream<List<Product>> watchAll() {
    return _productDao.watchAllActive().map(
          (rows) => rows.map(_toProduct).toList(),
        );
  }

  Future<List<Product>> getAll() async {
    final rows = await _productDao.getAllActive();
    return rows.map(_toProduct).toList();
  }

  Future<Product?> getById(String id) async {
    final row = await _productDao.getById(id);
    return row == null ? null : _toProduct(row);
  }

  Future<Product?> getByBarcode(String barcode) async {
    final row = await _productDao.getByBarcode(barcode);
    return row == null ? null : _toProduct(row);
  }

  Future<void> createProduct(Product product) async {
    _validate(product);
    final now = DateTime.now().millisecondsSinceEpoch;
    final id = product.id.isEmpty ? const Uuid().v4() : product.id;

    await _productDao.insertProduct(ProductsCompanion.insert(
      id: id,
      name: product.name,
      price: product.price,
      category: product.category,
      stockQty: Value(product.stockQty),
      barcode: Value(product.barcode),
      imageFilename: Value(product.imageFilename),
      imageUrl: Value(product.imageUrl),
      isDeleted: const Value(false),
      isSynced: const Value(false),
      createdAt: now,
      updatedAt: now,
    ));

    // Remove any stale pending entries before re-enqueueing (deduplication).
    await _syncDao.removePendingForRecord('products', id);
    await _addSyncEntry('products', id, 'INSERT', {
      'id': id,
      'name': product.name,
      'price': product.price,
      'category': product.category,
      'stock_qty': product.stockQty,
      'barcode': product.barcode,
      'image_filename': product.imageFilename,
      'image_url': product.imageUrl,
    });
  }

  Future<void> updateProduct(Product product) async {
    _validate(product);
    final now = DateTime.now().millisecondsSinceEpoch;

    await _productDao.updateProduct(ProductsCompanion(
      id: Value(product.id),
      name: Value(product.name),
      price: Value(product.price),
      category: Value(product.category),
      stockQty: Value(product.stockQty),
      barcode: Value(product.barcode),
      imageFilename: Value(product.imageFilename),
      imageUrl: Value(product.imageUrl),
      isSynced: const Value(false),
      updatedAt: Value(now),
    ));

    // Remove any stale pending entries before re-enqueueing (deduplication).
    await _syncDao.removePendingForRecord('products', product.id);
    await _addSyncEntry('products', product.id, 'UPDATE', {
      'id': product.id,
      'name': product.name,
      'price': product.price,
      'category': product.category,
      'stock_qty': product.stockQty,
      'barcode': product.barcode,
      'image_filename': product.imageFilename,
      'image_url': product.imageUrl,
    });
  }

  Future<void> deleteProduct(String id) async {
    await _productDao.softDelete(id);

    await _addSyncEntry('products', id, 'DELETE', {'id': id});
  }

  Future<void> decrementStock(String productId, int amount) async {
    await _productDao.decrementStock(productId, amount);

    await _addSyncEntry('products', productId, 'DECREMENT', {
      'id': productId,
      'amount': amount,
    });
  }

  void _validate(Product product) {
    if (product.name.trim().isEmpty) {
      throw Exception('Product name cannot be empty');
    }
    if (product.price <= 0) {
      throw Exception('Product price must be greater than 0');
    }
    if (product.stockQty < 0) {
      throw Exception('Stock quantity cannot be negative');
    }
    if (!ASSIGNABLE_CATEGORIES.contains(product.category)) {
      throw Exception('Invalid product category: ${product.category}');
    }
  }

  Future<void> _addSyncEntry(
    String table,
    String recordId,
    String action,
    Map<String, dynamic> payload,
  ) async {
    await _syncDao.addToQueue(SyncQueueCompanion.insert(
      targetTable: table,
      recordId: recordId,
      action: action,
      payload: jsonEncode(payload),
      priority: action == 'DECREMENT' ? 4 : 3,
      createdAt: DateTime.now().millisecondsSinceEpoch,
    ));
  }

  static Product _toProduct(ProductRow row) {
    return Product(
      id: row.id,
      barcode: row.barcode,
      name: row.name,
      price: row.price,
      category: row.category,
      stockQty: row.stockQty,
      imageFilename: row.imageFilename,
      imageUrl: row.imageUrl,
      isDeleted: row.isDeleted,
    );
  }
}
