import 'package:drift/drift.dart';

import '../database.dart';
import '../tables/orders_table.dart';
import '../tables/order_items_table.dart';

part 'order_dao.g.dart';

@DriftAccessor(tables: [Orders, OrderItems])
class OrderDao extends DatabaseAccessor<AppDatabase> with _$OrderDaoMixin {
  OrderDao(super.db);

  Stream<List<OrderRow>> watchOrders() {
    return (select(orders)
          ..orderBy([(o) => OrderingTerm.desc(o.createdAt)]))
        .watch();
  }

  Future<List<OrderRow>> getAll() {
    return (select(orders)
          ..orderBy([(o) => OrderingTerm.desc(o.createdAt)]))
        .get();
  }

  Future<OrderRow?> getById(String id) {
    return (select(orders)..where((o) => o.id.equals(id)))
        .getSingleOrNull();
  }

  Future<List<OrderItemRow>> getItemsForOrder(String orderId) {
    return (select(orderItems)
          ..where((i) => i.orderId.equals(orderId)))
        .get();
  }

  Future<OrderRow?> getLastOrder() {
    return (select(orders)
          ..orderBy([(o) => OrderingTerm.desc(o.createdAt)])
          ..limit(1))
        .getSingleOrNull();
  }

  Future<void> insertOrderWithItems(
    OrdersCompanion order,
    List<OrderItemsCompanion> items,
  ) {
    return transaction(() async {
      await into(orders).insert(order);
      for (final item in items) {
        await into(orderItems).insert(item);
      }
    });
  }

  Future<void> setOrderSynced(String orderId, bool isSynced) {
    return (update(orders)..where((o) => o.id.equals(orderId))).write(
      OrdersCompanion(isSynced: Value(isSynced)),
    );
  }

  Future<void> replaceProductIdReferences(String oldId, String newId) {
    return customUpdate(
      'UPDATE order_items SET product_id = ? WHERE product_id = ?',
      variables: [
        Variable.withString(newId),
        Variable.withString(oldId),
      ],
      updates: {orderItems},
      updateKind: UpdateKind.update,
    );
  }

  Future<int> getOrderCountForDate(DateTime date) {
    final startOfDay = DateTime(date.year, date.month, date.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));
    return (select(orders)
          ..where((o) =>
              o.createdAt
                  .isBiggerOrEqualValue(startOfDay.millisecondsSinceEpoch) &
              o.createdAt.isSmallerThanValue(endOfDay.millisecondsSinceEpoch)))
        .get()
        .then((rows) => rows.length);
  }

  Future<List<OrderRow>> getOrdersForPeriod(DateTime start, DateTime end) {
    return (select(orders)
          ..where((o) =>
              o.createdAt
                  .isBiggerOrEqualValue(start.millisecondsSinceEpoch) &
              o.createdAt.isSmallerThanValue(end.millisecondsSinceEpoch))
          ..orderBy([(o) => OrderingTerm.desc(o.createdAt)]))
        .get();
  }

  Future<void> upsertOrder(OrdersCompanion order) {
    return into(orders).insertOnConflictUpdate(order);
  }

  Future<void> upsertOrderItem(OrderItemsCompanion item) {
    return into(orderItems).insertOnConflictUpdate(item);
  }
}
