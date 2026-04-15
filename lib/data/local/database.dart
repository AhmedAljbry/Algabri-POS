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
  int get schemaVersion => 3;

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
        },
      );

  static QueryExecutor _openConnection() {
    return driftDatabase(name: 'nexus_pos');
  }
}

