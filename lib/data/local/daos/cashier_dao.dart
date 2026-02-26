import 'package:drift/drift.dart';

import '../database.dart';
import '../tables/cashier_profiles_table.dart';

part 'cashier_dao.g.dart';

@DriftAccessor(tables: [CashierProfiles])
class CashierDao extends DatabaseAccessor<AppDatabase>
    with _$CashierDaoMixin {
  CashierDao(super.db);

  Future<List<CashierProfileRow>> getAllActive() {
    return (select(cashierProfiles)
          ..where((c) => c.isActive.equals(true))
          ..orderBy([(c) => OrderingTerm.asc(c.name)]))
        .get();
  }

  Future<CashierProfileRow?> getByName(String name) {
    return (select(cashierProfiles)
          ..where(
              (c) => c.name.equals(name) & c.isActive.equals(true)))
        .getSingleOrNull();
  }

  Future<CashierProfileRow?> getById(String id) {
    return (select(cashierProfiles)..where((c) => c.id.equals(id)))
        .getSingleOrNull();
  }

  Future<void> insertCashier(CashierProfilesCompanion cashier) {
    return into(cashierProfiles).insert(cashier);
  }

  Future<void> deactivateCashier(String id) {
    return (update(cashierProfiles)..where((c) => c.id.equals(id)))
        .write(const CashierProfilesCompanion(
      isActive: Value(false),
    ));
  }

  Future<int> getActiveCount() {
    return getAllActive().then((rows) => rows.length);
  }
}
