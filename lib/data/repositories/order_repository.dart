import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../core/constants/app_constants.dart';
import '../../core/models/cart_item_model.dart';
import '../../core/models/order_model.dart';
import '../../core/utils/invoice_hasher.dart';
import '../local/database.dart';
import '../local/daos/order_dao.dart';
import '../local/daos/settings_dao.dart';
import '../local/daos/sync_dao.dart';
import 'product_repository.dart';

class OrderRepository {
  final OrderDao _orderDao;
  final SettingsDao _settingsDao;
  final SyncDao _syncDao;
  final ProductRepository _productRepository;

  OrderRepository(AppDatabase db, this._productRepository)
      : _orderDao = db.orderDao,
        _settingsDao = db.settingsDao,
        _syncDao = db.syncDao;

  Stream<List<Order>> watchAll() {
    return _orderDao.watchOrders().asyncMap((rows) async {
      final orders = <Order>[];
      for (final row in rows) {
        final items = await _orderDao.getItemsForOrder(row.id);
        orders.add(_toOrder(row, items));
      }
      return orders;
    });
  }

  Future<List<Order>> getAll() async {
    final rows = await _orderDao.getAll();
    final orders = <Order>[];
    for (final row in rows) {
      final items = await _orderDao.getItemsForOrder(row.id);
      orders.add(_toOrder(row, items));
    }
    return orders;
  }

  Future<Order?> getById(String id) async {
    final row = await _orderDao.getById(id);
    if (row == null) return null;
    final items = await _orderDao.getItemsForOrder(id);
    return _toOrder(row, items);
  }

  Future<Order> createOrder({
    required List<CartItem> cartItems,
    required String paymentMethod,
    required String cashierName,
    double? amountReceived,
  }) async {
    if (cartItems.isEmpty) {
      throw Exception('Cannot create order with empty cart');
    }

    const uuid = Uuid();
    final orderId = uuid.v4();
    final now = DateTime.now();
    final nowMs = now.millisecondsSinceEpoch;

    // Compute totals
    final subtotal = cartItems.fold<double>(
      0.0,
      (sum, item) => sum + item.subtotal,
    );
    final taxAmount =
        double.parse((subtotal * VAT_RATE).toStringAsFixed(2));
    final total =
        double.parse((subtotal + taxAmount).toStringAsFixed(2));

    // Generate invoice number
    final invoiceCount = await _settingsDao.getNextInvoiceNumber();
    final dateStr =
        '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';
    final invoiceNumber =
        'INV-$dateStr-${invoiceCount.toString().padLeft(3, '0')}';

    // Compute hash chain
    final lastOrder = await _orderDao.getLastOrder();
    String previousHash;
    if (lastOrder == null) {
      previousHash = InvoiceHasher.genesisHash;
    } else {
      previousHash = InvoiceHasher.computeHash(
        lastOrder.invoiceNumber,
        lastOrder.total,
        lastOrder.createdAt,
      );
    }

    // Compute change for cash payments
    double? changeAmount;
    if (paymentMethod == 'cash' && amountReceived != null) {
      changeAmount =
          double.parse((amountReceived - total).toStringAsFixed(2));
    }

    // Create order companion
    final orderCompanion = OrdersCompanion.insert(
      id: orderId,
      invoiceNumber: invoiceNumber,
      cashierName: cashierName,
      subtotal: subtotal,
      taxAmount: taxAmount,
      total: total,
      paymentMethod: paymentMethod,
      amountReceived: Value(amountReceived),
      changeAmount: Value(changeAmount),
      previousHash: Value(previousHash),
      isSynced: const Value(false),
      createdAt: nowMs,
    );

    // Create order item companions
    final orderItemCompanions = cartItems.map((cartItem) {
      return OrderItemsCompanion.insert(
        id: uuid.v4(),
        orderId: orderId,
        productId: cartItem.product.id,
        productName: cartItem.product.name,
        productPrice: cartItem.product.price,
        quantity: cartItem.quantity,
        subtotal: cartItem.subtotal,
      );
    }).toList();

    // Insert order + items in a single transaction
    await _orderDao.insertOrderWithItems(orderCompanion, orderItemCompanions);

    // Decrement stock for each product
    for (final cartItem in cartItems) {
      await _productRepository.decrementStock(
        cartItem.product.id,
        cartItem.quantity,
      );
    }

    // Add sync queue entries
    await _syncDao.addToQueue(SyncQueueCompanion.insert(
      targetTable: 'orders',
      recordId: orderId,
      action: 'INSERT',
      payload: jsonEncode({
        'id': orderId,
        'invoice_number': invoiceNumber,
        'cashier_name': cashierName,
        'subtotal': subtotal,
        'tax_amount': taxAmount,
        'total': total,
        'payment_method': paymentMethod,
        'amount_received': amountReceived,
        'change_amount': changeAmount,
        'previous_hash': previousHash,
        'created_at': nowMs,
      }),
      priority: 1,
      createdAt: nowMs,
    ));

    for (final itemCompanion in orderItemCompanions) {
      await _syncDao.addToQueue(SyncQueueCompanion.insert(
        targetTable: 'order_items',
        recordId: itemCompanion.id.value,
        action: 'INSERT',
        payload: jsonEncode({
          'id': itemCompanion.id.value,
          'order_id': orderId,
          'product_id': itemCompanion.productId.value,
          'product_name': itemCompanion.productName.value,
          'product_price': itemCompanion.productPrice.value,
          'quantity': itemCompanion.quantity.value,
          'subtotal': itemCompanion.subtotal.value,
        }),
        priority: 2,
        createdAt: nowMs,
      ));
    }

    // Return the created order as a domain model
    final items = cartItems
        .map((cartItem) => OrderItem(
              id: orderItemCompanions
                  .firstWhere(
                    (c) => c.productId.value == cartItem.product.id,
                  )
                  .id
                  .value,
              productId: cartItem.product.id,
              productName: cartItem.product.name,
              productPrice: cartItem.product.price,
              quantity: cartItem.quantity,
              subtotal: cartItem.subtotal,
            ))
        .toList();

    return Order(
      id: orderId,
      invoiceNumber: invoiceNumber,
      cashierName: cashierName,
      subtotal: subtotal,
      taxAmount: taxAmount,
      total: total,
      paymentMethod: paymentMethod,
      amountReceived: amountReceived,
      changeAmount: changeAmount,
      isSynced: false,
      createdAt: now,
      items: items,
    );
  }

  Future<DashboardMetrics> getDashboardMetrics() async {
    final now = DateTime.now();
    final startOfToday = DateTime(now.year, now.month, now.day);
    final endOfToday = startOfToday.add(const Duration(days: 1));

    final todayOrders = await _orderDao.getOrdersForPeriod(
      startOfToday,
      endOfToday,
    );

    final todaySales = todayOrders.fold<double>(
      0.0,
      (sum, order) => sum + order.total,
    );

    final avgOrder =
        todayOrders.isEmpty ? 0.0 : todaySales / todayOrders.length;

    // Top products: aggregate from all orders
    final allOrders = await _orderDao.getAll();
    final productSales = <String, TopProduct>{};

    for (final order in allOrders) {
      final items = await _orderDao.getItemsForOrder(order.id);
      for (final item in items) {
        final existing = productSales[item.productId];
        if (existing != null) {
          productSales[item.productId] = TopProduct(
            name: item.productName,
            totalQuantity: existing.totalQuantity + item.quantity,
            totalRevenue: existing.totalRevenue + item.subtotal,
          );
        } else {
          productSales[item.productId] = TopProduct(
            name: item.productName,
            totalQuantity: item.quantity,
            totalRevenue: item.subtotal,
          );
        }
      }
    }

    final topProducts = productSales.values.toList()
      ..sort((a, b) => b.totalRevenue.compareTo(a.totalRevenue));

    return DashboardMetrics(
      todaySales: todaySales,
      todayOrders: todayOrders.length,
      avgOrderValue: double.parse(avgOrder.toStringAsFixed(2)),
      topProducts: topProducts.take(5).toList(),
    );
  }

  static Order _toOrder(OrderRow row, List<OrderItemRow> itemRows) {
    return Order(
      id: row.id,
      invoiceNumber: row.invoiceNumber,
      cashierName: row.cashierName,
      subtotal: row.subtotal,
      taxAmount: row.taxAmount,
      total: row.total,
      paymentMethod: row.paymentMethod,
      amountReceived: row.amountReceived,
      changeAmount: row.changeAmount,
      isSynced: row.isSynced,
      createdAt: DateTime.fromMillisecondsSinceEpoch(row.createdAt),
      items: itemRows.map(_toOrderItem).toList(),
    );
  }

  static OrderItem _toOrderItem(OrderItemRow row) {
    return OrderItem(
      id: row.id,
      productId: row.productId,
      productName: row.productName,
      productPrice: row.productPrice,
      quantity: row.quantity,
      subtotal: row.subtotal,
    );
  }
}

class DashboardMetrics {
  final double todaySales;
  final int todayOrders;
  final double avgOrderValue;
  final List<TopProduct> topProducts;

  const DashboardMetrics({
    required this.todaySales,
    required this.todayOrders,
    required this.avgOrderValue,
    required this.topProducts,
  });
}

class TopProduct {
  final String name;
  final int totalQuantity;
  final double totalRevenue;

  const TopProduct({
    required this.name,
    required this.totalQuantity,
    required this.totalRevenue,
  });
}
