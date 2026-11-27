import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../core/auth/local_session.dart';
import '../../core/models/product_model.dart';
import '../../core/models/sale_totals.dart';
import '../local/database.dart';

class ProductRepository {
  ProductRepository(this._db, this._session);

  final AppDatabase _db;
  final LocalSession _session;

  Stream<List<Product>> watchAll() {
    _session.requireUser();
    return _db.productDao.watchAllActive().map((rows) {
      _session.requireUser();
      return rows.map(toProduct).toList();
    });
  }

  Future<List<Product>> getAll() async {
    _session.requireUser();
    return (await _db.productDao.getAllActive()).map(toProduct).toList();
  }

  Future<Product?> getById(String id) async {
    _session.requireUser();
    final row = await _db.productDao.getById(id);
    return row == null || row.isDeleted ? null : toProduct(row);
  }

  Future<Product?> getByBarcode(String barcode) async {
    _session.requireUser();
    final row = await _db.productDao.getByBarcode(barcode.trim());
    return row == null ? null : toProduct(row);
  }

  Future<void> createProduct(Product product) async {
    final actor = _session.requireOwner();
    final price = _validate(product);
    final id = product.id.isEmpty ? const Uuid().v4() : product.id;
    final now = DateTime.now().millisecondsSinceEpoch;
    await _db.transaction(() async {
      await _validateBarcode(product.barcode, id);
      await _db.productDao.insertProduct(
        ProductsCompanion.insert(
          id: id,
          name: product.name.trim(),
          price: fromMinor(price),
          priceMinor: Value(price),
          category: product.category.trim(),
          stockQty: Value(product.stockQty),
          sku: Value(product.sku?.trim()),
          costMinor: Value(toMinor(product.cost)),
          minimumStock: Value(product.minimumStock),
          barcode: Value(product.barcode?.trim()),
          imageFilename: Value(product.imageFilename),
          createdAt: now,
          updatedAt: now,
        ),
      );
      await recordStock(_db, actor.id, id, product.stockQty, 'initial', now);
      await _db.audit(actor.id, 'product.create', id, now);
    });
  }

  Future<void> updateProduct(Product product, {int? expectedStock}) async {
    final actor = _session.requireOwner();
    final price = _validate(product);
    final now = DateTime.now().millisecondsSinceEpoch;
    await _db.transaction(() async {
      final existing = await _db.productDao.getById(product.id);
      if (existing == null || existing.isDeleted) {
        throw StateError('Product is archived or unavailable.');
      }
      await _validateBarcode(product.barcode, product.id);
      final int stock;
      if (expectedStock == null || existing.stockQty == expectedStock) {
        stock = product.stockQty;
      } else if (product.stockQty == expectedStock) {
        stock = existing.stockQty;
      } else {
        throw StateError(
          'Stock changed. Reopen the product before adjusting stock.',
        );
      }
      await _db.productDao.updateProduct(
        ProductsCompanion(
          id: Value(product.id),
          name: Value(product.name.trim()),
          price: Value(fromMinor(price)),
          priceMinor: Value(price),
          category: Value(product.category.trim()),
          stockQty: Value(stock),
          sku: Value(product.sku?.trim()),
          costMinor: Value(toMinor(product.cost)),
          minimumStock: Value(product.minimumStock),
          barcode: Value(product.barcode?.trim()),
          imageFilename: Value(product.imageFilename),
          updatedAt: Value(now),
        ),
      );
      await recordStock(
        _db,
        actor.id,
        product.id,
        stock - existing.stockQty,
        'adjustment',
        now,
      );
      await _db.audit(actor.id, 'product.update', product.id, now);
    });
  }

  Future<void> deleteProduct(String id) async {
    final actor = _session.requireOwner();
    await _db.transaction(() async {
      await _db.productDao.softDelete(id);
      await _db.audit(
        actor.id,
        'product.archive',
        id,
        DateTime.now().millisecondsSinceEpoch,
      );
    });
  }

  Future<void> importProducts(List<Product> products) {
    _session.requireOwner();
    return _db.transaction(() async {
      for (final product in products) {
        await createProduct(product);
      }
    });
  }

  Future<void> _validateBarcode(String? barcode, String id) async {
    if (barcode == null || barcode.trim().isEmpty) return;
    final row = await _db.productDao.getByBarcode(barcode.trim());
    if (row != null && row.id != id) {
      throw const FormatException('Barcode is already in use.');
    }
  }

  int _validate(Product product) {
    final price = toMinor(product.price);
    if (product.name.trim().isEmpty ||
        product.category.trim().isEmpty ||
        price == 0 ||
        product.stockQty < 0 ||
        product.stockQty > 1000000 ||
        product.minimumStock < 0 ||
        product.minimumStock > 1000000) {
      throw const FormatException(
        'Check the product name, category, price and stock.',
      );
    }
    return price;
  }

  static Future<void> recordStock(
    AppDatabase db,
    String actor,
    String id,
    int delta,
    String reason,
    int timestamp,
  ) async {
    if (delta == 0) return;
    await db.customStatement(
      'INSERT INTO stock_movements(product_id, delta, reason, actor, created_at) VALUES (?, ?, ?, ?, ?)',
      [id, delta, reason, actor, timestamp],
    );
  }

  static Product toProduct(ProductRow row) => Product(
    id: row.id,
    name: row.name,
    price: row.priceMinor == null ? row.price : fromMinor(row.priceMinor!),
    cost: fromMinor(row.costMinor),
    minimumStock: row.minimumStock,
    sku: row.sku,
    category: row.category,
    stockQty: row.stockQty,
    barcode: row.barcode,
    imageFilename: row.imageFilename,
    isDeleted: row.isDeleted,
  );
}
