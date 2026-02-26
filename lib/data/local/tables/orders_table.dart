import 'package:drift/drift.dart';

@DataClassName('OrderRow')
class Orders extends Table {
  TextColumn get id => text()();
  TextColumn get invoiceNumber => text()();
  TextColumn get cashierName => text()();
  RealColumn get subtotal => real()();
  RealColumn get taxAmount => real()();
  RealColumn get total => real()();
  TextColumn get paymentMethod => text()();
  RealColumn get amountReceived => real().nullable()();
  RealColumn get changeAmount => real().nullable()();
  TextColumn get previousHash =>
      text().withDefault(const Constant('0'))();
  BoolColumn get isSynced =>
      boolean().withDefault(const Constant(false))();
  IntColumn get createdAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}
