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

  /// Returns ALL cashiers (active + inactive) for owner management view.
  Future<List<CashierProfileRow>> getAllCashiers() {
    return (select(cashierProfiles)
          ..orderBy([(c) => OrderingTerm.asc(c.name)]))
        .get();
  }

  /// Returns ALL cashiers for sync backfill purposes.
  Future<List<CashierProfileRow>> getAllCashiersForSync() {
    return select(cashierProfiles).get();
  }

  Future<CashierProfileRow?> getByName(String name) {
    return (select(cashierProfiles)
          ..where(
              (c) => c.name.equals(name) & c.isActive.equals(true)))
        .getSingleOrNull();
  }

  Future<CashierProfileRow?> getByNameAny(String name) {
    return (select(cashierProfiles)..where((c) => c.name.equals(name)))
        .getSingleOrNull();
  }

  Future<CashierProfileRow?> getById(String id) {
    return (select(cashierProfiles)..where((c) => c.id.equals(id)))
        .getSingleOrNull();
  }

  Future<void> insertCashier(CashierProfilesCompanion cashier) {
    return into(cashierProfiles).insert(cashier);
  }

  /// Upserts a cashier received from the server (Last-Write-Wins by updatedAt).
  Future<void> upsertCashier(CashierProfilesCompanion cashier) {
    return into(cashierProfiles).insertOnConflictUpdate(cashier);
  }

  Future<void> deactivateCashier(String id) {
    return (update(cashierProfiles)..where((c) => c.id.equals(id)))
        .write(const CashierProfilesCompanion(
      isActive: Value(false),
    ));
  }

  Future<void> reactivateCashier(String id) {
    return (update(cashierProfiles)..where((c) => c.id.equals(id)))
        .write(const CashierProfilesCompanion(
      isActive: Value(true),
    ));
  }

  Future<void> updateName(String id, String newName) {
    return (update(cashierProfiles)..where((c) => c.id.equals(id)))
        .write(CashierProfilesCompanion(name: Value(newName)));
  }

  Future<void> updatePin(String id, String hash, String salt) {
    return (update(cashierProfiles)..where((c) => c.id.equals(id)))
        .write(CashierProfilesCompanion(
      pinHash: Value(hash),
      pinSalt: Value(salt),
    ));
  }

  Future<int> getActiveCount() {
    return getAllActive().then((rows) => rows.length);
  }
}
