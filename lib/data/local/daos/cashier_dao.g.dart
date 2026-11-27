// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'cashier_dao.dart';

// ignore_for_file: type=lint
mixin _$CashierDaoMixin on DatabaseAccessor<AppDatabase> {
  $CashierProfilesTable get cashierProfiles => attachedDatabase.cashierProfiles;
  CashierDaoManager get managers => CashierDaoManager(this);
}

class CashierDaoManager {
  final _$CashierDaoMixin _db;
  CashierDaoManager(this._db);
  $$CashierProfilesTableTableManager get cashierProfiles =>
      $$CashierProfilesTableTableManager(
        _db.attachedDatabase,
        _db.cashierProfiles,
      );
}
