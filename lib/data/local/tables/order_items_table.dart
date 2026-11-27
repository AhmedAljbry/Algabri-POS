import 'package:drift/drift.dart';

@DataClassName('OrderItemRow')
class OrderItems extends Table {
  TextColumn get id => text()();
  TextColumn get orderId => text()();
  TextColumn get productId => text()();
  TextColumn get productName => text()();
  IntColumn get unitPriceMinor => integer().nullable()();
  IntColumn get subtotalMinor => integer().nullable()();
  RealColumn get productPrice => real()();
  IntColumn get quantity => integer()();
  RealColumn get subtotal => real()();

  @override
  Set<Column> get primaryKey => {id};
}
