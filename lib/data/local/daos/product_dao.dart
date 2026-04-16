import 'package:drift/drift.dart';

import '../database.dart';
import '../tables/products_table.dart';

part 'product_dao.g.dart';

@DriftAccessor(tables: [Products])
class ProductDao extends DatabaseAccessor<AppDatabase>
    with _$ProductDaoMixin {
  ProductDao(super.db);

  Stream<List<ProductRow>> watchAllActive() {
    return (select(products)
          ..where((p) => p.isDeleted.equals(false))
          ..orderBy([(p) => OrderingTerm.asc(p.name)]))
        .watch();
  }

  Future<List<ProductRow>> getAllActive() {
    return (select(products)
          ..where((p) => p.isDeleted.equals(false))
          ..orderBy([(p) => OrderingTerm.asc(p.name)]))
        .get();
  }

  Future<List<ProductRow>> getAllRows() {
    return (select(products)..orderBy([(p) => OrderingTerm.asc(p.name)])).get();
  }

  Future<ProductRow?> getById(String id) {
    return (select(products)..where((p) => p.id.equals(id)))
        .getSingleOrNull();
  }

  /// Idempotent insert: if a row with the same [id] already exists, all
  /// columns are updated in-place (INSERT OR REPLACE semantics).
  Future<void> insertProduct(ProductsCompanion product) {
    return into(products).insertOnConflictUpdate(product);
  }

  /// Explicit upsert used by the pull-from-server path.
  Future<void> upsertProduct(ProductsCompanion product) {
    return into(products).insertOnConflictUpdate(product);
  }

  Future<void> updateProduct(ProductsCompanion product) {
    return (update(products)..where((p) => p.id.equals(product.id.value)))
        .write(product);
  }

  Future<ProductRow?> getByBarcode(String barcode) {
    return (select(products)
          ..where((p) =>
              p.barcode.equals(barcode) & p.isDeleted.equals(false)))
        .getSingleOrNull();
  }

  Future<void> softDelete(String id) {
    final now = DateTime.now().millisecondsSinceEpoch;
    return (update(products)..where((p) => p.id.equals(id))).write(
      ProductsCompanion(
        isDeleted: const Value(true),
        isSynced: const Value(false),
        updatedAt: Value(now),
      ),
    );
  }

  Future<void> decrementStock(String productId, int amount) {
    return customUpdate(
      'UPDATE products SET stock_qty = MAX(stock_qty - ?, 0), '
      'is_synced = 0, updated_at = ? WHERE id = ?',
      variables: [
        Variable.withInt(amount),
        Variable.withInt(DateTime.now().millisecondsSinceEpoch),
        Variable.withString(productId),
      ],
      updates: {products},
      updateKind: UpdateKind.update,
    );
  }

  Future<void> setProductSynced(String productId, bool isSynced) {
    return (update(products)..where((p) => p.id.equals(productId))).write(
      ProductsCompanion(isSynced: Value(isSynced)),
    );
  }

  Future<void> replaceProductId(String oldId, String newId) {
    return customUpdate(
      'UPDATE products SET id = ? WHERE id = ?',
      variables: [
        Variable.withString(newId),
        Variable.withString(oldId),
      ],
      updates: {products},
      updateKind: UpdateKind.update,
    );
  }

  Future<List<ProductRow>> getUnsyncedProducts() {
    return (select(products)..where((p) => p.isSynced.equals(false))).get();
  }
}
