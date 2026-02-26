import 'package:drift/drift.dart';

import '../core/dummy_data.dart';
import '../core/utils/pin_hasher.dart';
import '../data/local/database.dart';

class DemoService {
  final AppDatabase _db;

  DemoService(this._db);

  Future<bool> isDatabaseEmpty() async {
    final products = await _db.productDao.getAllActive();
    return products.isEmpty;
  }

  Future<void> seedProducts() async {
    final now = DateTime.now().millisecondsSinceEpoch;

    for (final product in dummyProducts) {
      await _db.productDao.insertProduct(ProductsCompanion.insert(
        id: product.id,
        name: product.name,
        price: product.price,
        category: product.category,
        stockQty: Value(product.stockQty),
        barcode: Value(product.barcode),
        imageFilename: Value(product.imageFilename),
        isDeleted: const Value(false),
        isSynced: const Value(false),
        createdAt: now,
        updatedAt: now,
      ));
    }
  }

  Future<void> seedDefaultCashiers() async {
    // Ahmed with PIN 1234
    final ahmedSalt = PinHasher.generateSalt();
    final ahmedHash = PinHasher.hashPin('1234', ahmedSalt);
    await _db.cashierDao.insertCashier(CashierProfilesCompanion.insert(
      id: 'cashier-ahmed',
      name: 'Ahmed',
      pinHash: ahmedHash,
      pinSalt: ahmedSalt,
      isActive: const Value(true),
      createdAt: DateTime.now().millisecondsSinceEpoch,
    ));

    // Sara with PIN 5678
    final saraSalt = PinHasher.generateSalt();
    final saraHash = PinHasher.hashPin('5678', saraSalt);
    await _db.cashierDao.insertCashier(CashierProfilesCompanion.insert(
      id: 'cashier-sara',
      name: 'Sara',
      pinHash: saraHash,
      pinSalt: saraSalt,
      isActive: const Value(true),
      createdAt: DateTime.now().millisecondsSinceEpoch,
    ));
  }

  Future<void> seedDefaultSettings() async {
    await _db.settingsDao.setValue('store_name', 'Nexus POS');
    await _db.settingsDao.setValue('vat_number', '');
    await _db.settingsDao.setValue('invoice_counter', '0');
    await _db.settingsDao.setValue('is_demo_mode', 'true');
  }

  Future<void> seedAll() async {
    await seedProducts();
    await seedDefaultCashiers();
    await seedDefaultSettings();
  }

  Future<void> resetDemo() async {
    // Delete all data from all tables
    await _db.delete(_db.orderItems).go();
    await _db.delete(_db.orders).go();
    await _db.delete(_db.products).go();
    await _db.delete(_db.syncQueue).go();
    await _db.delete(_db.cashierProfiles).go();
    await _db.delete(_db.appSettingsTable).go();

    // Re-seed
    await seedAll();
  }
}
