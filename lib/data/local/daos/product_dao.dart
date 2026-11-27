import 'package:drift/drift.dart';

import '../database.dart';
import '../tables/products_table.dart';

part 'product_dao.g.dart';

@DriftAccessor(tables: [Products])
class ProductDao extends DatabaseAccessor<AppDatabase> with _$ProductDaoMixin {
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
    return (select(products)..where((p) => p.id.equals(id))).getSingleOrNull();
  }

  Future<void> insertProduct(ProductsCompanion product) =>
      into(products).insert(product);

  Future<void> updateProduct(ProductsCompanion product) => (update(
    products,
  )..where((p) => p.id.equals(product.id.value))).write(product);

  Future<ProductRow?> getByBarcode(String barcode) async {
    final rows =
        await (select(products)
              ..where(
                (p) => p.barcode.equals(barcode) & p.isDeleted.equals(false),
              )
              ..limit(2))
            .get();
    if (rows.length > 1) {
      throw StateError('Resolve duplicate barcodes before using this product.');
    }
    return rows.firstOrNull;
  }

  Future<void> softDelete(String id) =>
      (update(products)..where((p) => p.id.equals(id))).write(
        ProductsCompanion(
          isDeleted: const Value(true),
          updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
        ),
      );

  Future<bool> deductStock(
    String productId,
    int quantity,
    int timestamp,
  ) async {
    final updated = await customUpdate(
      'UPDATE products SET stock_qty = stock_qty - ?, updated_at = ? '
      'WHERE id = ? AND stock_qty >= ? AND is_deleted = 0',
      variables: [
        Variable.withInt(quantity),
        Variable.withInt(timestamp),
        Variable.withString(productId),
        Variable.withInt(quantity),
      ],
      updates: {products},
      updateKind: UpdateKind.update,
    );
    return updated == 1;
  }
}
