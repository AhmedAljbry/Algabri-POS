import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'tables/products_table.dart';
import 'tables/orders_table.dart';
import 'tables/order_items_table.dart';
import 'tables/sync_queue_table.dart';
import 'tables/cashier_profiles_table.dart';
import 'tables/app_settings_table.dart';

import 'daos/product_dao.dart';
import 'daos/order_dao.dart';
import 'daos/sync_dao.dart';
import 'daos/cashier_dao.dart';
import 'daos/settings_dao.dart';

part 'database.g.dart';

@DriftDatabase(
  tables: [
    Products,
    Orders,
    OrderItems,
    SyncQueue,
    CashierProfiles,
    AppSettingsTable,
  ],
  daos: [
    ProductDao,
    OrderDao,
    SyncDao,
    CashierDao,
    SettingsDao,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  @override
  int get schemaVersion => 4;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) => m.createAll(),
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            // Add updated_at to cashier_profiles for cross-device sync (LWW).
            await customStatement(
              'ALTER TABLE cashier_profiles ADD COLUMN updated_at INTEGER NOT NULL DEFAULT 0',
            );
          }
          if (from < 3) {
            await m.addColumn(products, products.imageUrl);
          }
          if (from < 4) {
            // Remove duplicate products: keep only the newest row per
            // (name, category). Products table has UUID primary key so
            // duplicates share the same name+category but differ in id.
            await customStatement(
              '''
              DELETE FROM products
              WHERE id NOT IN (
                SELECT id FROM (
                  SELECT id,
                         ROW_NUMBER() OVER (
                           PARTITION BY name, category
                           ORDER BY updated_at DESC
                         ) AS rn
                  FROM products
                ) ranked
                WHERE rn = 1
              )
              ''',
            );
            // Remove orphaned sync queue entries whose product no longer exists.
            await customStatement(
              '''
              DELETE FROM sync_queue
              WHERE table_name = 'products'
                AND record_id NOT IN (SELECT id FROM products)
              ''',
            );
          }
        },
      );

  static QueryExecutor _openConnection() {
    return driftDatabase(name: 'nexus_pos');
  }
}

