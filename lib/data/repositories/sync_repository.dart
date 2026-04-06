import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';

import '../local/database.dart';
import '../local/daos/product_dao.dart';
import '../remote/product_remote.dart';

class SyncRepository {
  final ProductDao _productDao;
  final ProductRemote _productRemote;

  SyncRepository({
    required AppDatabase db,
    required ProductRemote productRemote,
  })  : _productDao = db.productDao,
        _productRemote = productRemote;

  /// Pull all products from the server and merge into local DB.
  /// Uses Last-Write-Wins by `updated_at`. Server stock_qty is canonical.
  Future<void> pullProducts() async {
    try {
      final remoteProducts = await _productRemote.fetchAll();
      debugPrint('[SyncRepository] Pulled ${remoteProducts.length} products from server');

      for (final remote in remoteProducts) {
        final id = remote['id'] as String;
        final localProduct = await _productDao.getById(id);

        if (localProduct == null) {
          // New product from server — insert locally
          await _productDao.insertProduct(ProductsCompanion.insert(
            id: id,
            name: remote['name'] as String,
            price: (remote['price'] as num).toDouble(),
            category: remote['category'] as String,
            stockQty: Value(remote['stock_qty'] as int? ?? 0),
            barcode: Value(remote['barcode'] as String?),
            imageFilename: Value(remote['image_filename'] as String?),
            isDeleted: Value(remote['is_deleted'] as bool? ?? false),
            isSynced: const Value(true),
            createdAt: remote['created_at'] as int,
            updatedAt: remote['updated_at'] as int,
          ));
        } else {
          final remoteUpdatedAt = remote['updated_at'] as int;
          if (remoteUpdatedAt > localProduct.updatedAt) {
            // Server is newer — overwrite local (LWW)
            // Always take server stock_qty (server is canonical)
            await _productDao.updateProduct(ProductsCompanion(
              id: Value(id),
              name: Value(remote['name'] as String),
              price: Value((remote['price'] as num).toDouble()),
              category: Value(remote['category'] as String),
              stockQty: Value(remote['stock_qty'] as int? ?? 0),
              barcode: Value(remote['barcode'] as String?),
              imageFilename: Value(remote['image_filename'] as String?),
              isDeleted: Value(remote['is_deleted'] as bool? ?? false),
              isSynced: const Value(true),
              updatedAt: Value(remoteUpdatedAt),
            ));
          }
        }
      }
    } catch (e) {
      debugPrint('[SyncRepository] pullProducts error: $e');
    }
  }
}
