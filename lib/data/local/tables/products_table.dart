import 'package:drift/drift.dart';

@DataClassName('ProductRow')
class Products extends Table {
  TextColumn get id => text()();
  TextColumn get barcode => text().nullable()();
  TextColumn get name => text().withLength(min: 1, max: 100)();
  RealColumn get price => real()();
  TextColumn get category => text()();
  IntColumn get stockQty => integer().withDefault(const Constant(0))();
  TextColumn get imageFilename => text().nullable()();
  TextColumn get imageUrl => text().nullable()();
  BoolColumn get isDeleted =>
      boolean().withDefault(const Constant(false))();
  BoolColumn get isSynced =>
      boolean().withDefault(const Constant(false))();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}
