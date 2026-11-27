import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

import 'daos/cashier_dao.dart';
import 'daos/order_dao.dart';
import 'daos/product_dao.dart';
import 'daos/settings_dao.dart';
import 'tables/app_settings_table.dart';
import 'tables/cashier_profiles_table.dart';
import 'tables/order_items_table.dart';
import 'tables/orders_table.dart';
import 'tables/products_table.dart';

part 'database.g.dart';

@DriftDatabase(
  tables: [Products, Orders, OrderItems, CashierProfiles, AppSettingsTable],
  daos: [ProductDao, OrderDao, CashierDao, SettingsDao],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
    : super(
        executor ??
            LazyDatabase(
              () async =>
                  NativeDatabase.createInBackground(await databaseFile()),
            ),
      );

  static Future<File> databaseFile() async => File(
    path.join(
      (await getApplicationDocumentsDirectory()).path,
      'nexus_pos.sqlite',
    ),
  );

  @override
  int get schemaVersion => 5;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await _createLocalTables();
    },
    onUpgrade: (m, from, to) => transaction(() async {
      if (from < 2) {
        await customStatement(
          'ALTER TABLE cashier_profiles ADD COLUMN updated_at INTEGER NOT NULL DEFAULT 0',
        );
      }
      if (from < 3) {
        await m.addColumn(products, products.imageUrl);
      }
      if (from < 5) {
        await m.addColumn(products, products.priceMinor);
        await m.addColumn(products, products.costMinor);
        await m.addColumn(products, products.minimumStock);
        await m.addColumn(products, products.sku);
        await m.addColumn(orders, orders.issuer);
        await m.addColumn(orders, orders.cashierId);
        await m.addColumn(orders, orders.subtotalMinor);
        await m.addColumn(orders, orders.taxMinor);
        await m.addColumn(orders, orders.totalMinor);
        await m.addColumn(orderItems, orderItems.unitPriceMinor);
        await m.addColumn(orderItems, orderItems.subtotalMinor);
        await customStatement('DROP TABLE IF EXISTS sync_queue');
        await customStatement(
          'UPDATE products SET image_url = NULL WHERE image_url IS NOT NULL',
        );
        await customStatement(
          "UPDATE cashier_profiles SET pin_hash = '', pin_salt = '' WHERE pin_hash NOT LIKE 'pbkdf2:v1:%'",
        );
        await _createLocalTables();
      }
    }),
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  Future<void> _createLocalTables() async {
    await customStatement(
      'CREATE INDEX IF NOT EXISTS orders_date_idx ON orders(created_at)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS order_items_order_idx ON order_items(order_id)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS product_barcode_idx ON products(barcode)',
    );
    await customStatement("""
      CREATE UNIQUE INDEX orders_number_local_idx ON orders(invoice_number)
      WHERE issuer IS NOT NULL
    """);
    await customStatement("""
      CREATE TABLE audit_events (
        id INTEGER PRIMARY KEY, actor TEXT NOT NULL, action TEXT NOT NULL,
        record_id TEXT NOT NULL, created_at INTEGER NOT NULL
      )
    """);
    await customStatement("""
      CREATE TABLE stock_movements (
        id INTEGER PRIMARY KEY, product_id TEXT NOT NULL REFERENCES products(id),
        delta INTEGER NOT NULL CHECK(delta <> 0), reason TEXT NOT NULL,
        actor TEXT NOT NULL, created_at INTEGER NOT NULL
      )
    """);
    await customStatement("""
      CREATE TABLE categories (name TEXT PRIMARY KEY COLLATE NOCASE)
    """);
    await customStatement("""
      CREATE TABLE customers (
        id TEXT PRIMARY KEY, name TEXT NOT NULL, phone TEXT, created_at INTEGER NOT NULL
      )
    """);
    await customStatement("""
      CREATE TABLE expenses (
        id TEXT PRIMARY KEY, category TEXT NOT NULL, amount_minor INTEGER NOT NULL CHECK(amount_minor > 0),
        currency TEXT NOT NULL, notes TEXT NOT NULL, spent_at INTEGER NOT NULL
      )
    """);
    await customStatement("""
      CREATE TABLE refunds (
        order_id TEXT PRIMARY KEY REFERENCES orders(id), reference TEXT NOT NULL UNIQUE,
        reason TEXT NOT NULL, actor TEXT NOT NULL, created_at INTEGER NOT NULL
      )
    """);
    await customStatement("""
      CREATE TABLE suspended_sales (
        id TEXT PRIMARY KEY, actor TEXT NOT NULL, payload TEXT NOT NULL, created_at INTEGER NOT NULL
      )
    """);
    await customStatement("""
      CREATE TABLE sale_item_costs (
        item_id TEXT PRIMARY KEY REFERENCES order_items(id), cost_minor INTEGER NOT NULL,
        category TEXT NOT NULL
      )
    """);
  }

  Future<void> audit(
    String actor,
    String action,
    String recordId,
    int timestamp,
  ) => customStatement(
    'INSERT INTO audit_events(actor, action, record_id, created_at) VALUES (?, ?, ?, ?)',
    [actor, action, recordId, timestamp],
  );
}
