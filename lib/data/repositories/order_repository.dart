import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../core/auth/local_session.dart';
import '../../core/models/cart_item_model.dart';
import '../../core/models/order_model.dart';
import '../../core/models/sale_totals.dart';
import '../../core/utils/invoice_hasher.dart';
import '../local/database.dart';
import 'product_repository.dart';
import 'settings_repository.dart';

class OrderRepository {
  OrderRepository(this._db, this._session);

  final AppDatabase _db;
  final LocalSession _session;
  static const _uuid = Uuid();

  Stream<List<Order>> watchAll() {
    _session.requireUser();
    return _db.orderDao.watchOrders().asyncMap((rows) async {
      final actor = _session.requireUser();
      return [
        for (final row in rows)
          if (_canRead(actor, row)) await _read(row),
      ];
    });
  }

  Future<List<Order>> getAll() async {
    final actor = _session.requireUser();
    return [
      for (final row in await _db.orderDao.getAll())
        if (_canRead(actor, row)) await _read(row),
    ];
  }

  Future<Order?> getById(String id) async {
    final actor = _session.requireUser();
    final row = await _db.orderDao.getById(id);
    return row == null || !_canRead(actor, row) ? null : _read(row);
  }

  bool _canRead(LocalIdentity actor, OrderRow order) =>
      actor.isOwner || actor.id == order.cashierId;

  Future<Order> _read(OrderRow row) async =>
      _toOrder(row, await _db.orderDao.getItemsForOrder(row.id));

  Future<Order> createOrder({
    required List<CartItem> cartItems,
    required String paymentMethod,
    required String requestId,
    double? amountReceived,
    int discountMinor = 0,
    String? customerId,
  }) {
    final actor = _session.requireUser();
    if (cartItems.isEmpty ||
        cartItems.length > 500 ||
        requestId.isEmpty ||
        !{'cash', 'card_external', 'bank_transfer'}.contains(paymentMethod)) {
      throw const FormatException('Review the cart and payment method.');
    }
    return _db.transaction(() async {
      final existing = await _db.orderDao.getById(requestId);
      if (existing != null) {
        if (existing.cashierId != actor.id) {
          throw StateError('This sale belongs to another user.');
        }
        return _read(existing);
      }

      final currentItems = <CartItem>[];
      final seen = <String>{};
      for (final item in cartItems) {
        final row = await _db.productDao.getById(item.product.id);
        if (!seen.add(item.product.id) ||
            item.quantity < 1 ||
            item.quantity > 10000 ||
            row == null ||
            row.isDeleted ||
            row.stockQty < item.quantity) {
          throw StateError('Check stock for ${item.product.name}.');
        }
        final product = ProductRepository.toProduct(row);
        if (toMinor(product.price) != toMinor(item.product.price)) {
          throw StateError(
            'The price changed for ${product.name}. Refresh the cart.',
          );
        }
        if (item.discountMinor < 0 ||
            item.discountMinor > toMinor(product.price) * item.quantity) {
          throw const FormatException('Invalid line discount.');
        }
        currentItems.add(
          CartItem(
            product: product,
            quantity: item.quantity,
            discountMinor: item.discountMinor,
          ),
        );
      }

      final settings = SettingsRepository(_db, _session);
      final saleSettings = await settings.saleSettings();
      final totals = SaleTotals.calculate(
        currentItems,
        taxBasisPoints: saleSettings.taxBasisPoints,
        taxIncluded: saleSettings.taxIncluded,
        discountMinor: discountMinor,
      );
      final cash = paymentMethod == 'cash' && amountReceived != null
          ? toMinor(amountReceived)
          : null;
      if (paymentMethod == 'cash' &&
          (cash == null || cash < totals.totalMinor)) {
        throw const FormatException('Cash received must cover the sale.');
      }
      final now = DateTime.now();
      final timestamp = now.millisecondsSinceEpoch;
      final date =
          '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';
      var invoice = '';
      do {
        final sequence = await _db.settingsDao.getNextInvoiceNumber();
        invoice = 'INV-$date-${sequence.toString().padLeft(3, '0')}';
      } while (await (_db.select(_db.orders)
                ..where((row) => row.invoiceNumber.equals(invoice))
                ..limit(1))
              .getSingleOrNull() !=
          null);

      if (customerId != null &&
          (await _db
                  .customSelect(
                    'SELECT id FROM customers WHERE id = ?',
                    variables: [Variable.withString(customerId)],
                  )
                  .getSingleOrNull()) ==
              null) {
        throw StateError('This customer no longer exists.');
      }
      final itemIds = {
        for (final line in currentItems) line.product.id: _uuid.v4(),
      };
      final snapshot = InvoiceIssuer(
        name: await settings.getStoreName(),
        address: await settings.getStoreAddress(),
        vatNumber: await settings.getVatNumber(),
        currency: saleSettings.currency,
        taxBasisPoints: saleSettings.taxBasisPoints,
        taxIncluded: saleSettings.taxIncluded,
        discountMinor: discountMinor,
        customerId: customerId,
      );
      final previous = await _db.orderDao.getLastOrder();
      await _db.orderDao.insertOrderWithItems(
        OrdersCompanion.insert(
          id: requestId,
          invoiceNumber: invoice,
          cashierName: actor.name,
          cashierId: Value(actor.id),
          issuer: Value(jsonEncode(snapshot.toJson())),
          subtotal: fromMinor(totals.subtotalMinor),
          taxAmount: fromMinor(totals.taxMinor),
          total: fromMinor(totals.totalMinor),
          subtotalMinor: Value(totals.subtotalMinor),
          taxMinor: Value(totals.taxMinor),
          totalMinor: Value(totals.totalMinor),
          paymentMethod: paymentMethod,
          amountReceived: Value(cash == null ? null : fromMinor(cash)),
          changeAmount: Value(
            cash == null ? null : fromMinor(cash - totals.totalMinor),
          ),
          previousHash: Value(
            previous == null
                ? InvoiceHasher.genesisHash
                : InvoiceHasher.computeHash(
                    previous.invoiceNumber,
                    previous.total,
                    previous.createdAt,
                  ),
          ),
          createdAt: timestamp,
        ),
        [
          for (final item in currentItems)
            OrderItemsCompanion.insert(
              id: itemIds[item.product.id]!,
              orderId: requestId,
              productId: item.product.id,
              productName: item.product.name,
              productPrice: item.product.price,
              unitPriceMinor: Value(toMinor(item.product.price)),
              subtotalMinor: Value(item.subtotalMinor),
              quantity: item.quantity,
              subtotal: item.subtotal,
            ),
        ],
      );
      for (final item in currentItems) {
        await _db.customStatement(
          'INSERT INTO sale_item_costs(item_id, cost_minor, category) VALUES (?, ?, ?)',
          [
            itemIds[item.product.id],
            toMinor(item.product.cost),
            item.product.category,
          ],
        );
        final updated = await _db.productDao.deductStock(
          item.product.id,
          item.quantity,
          timestamp,
        );
        if (!updated) {
          throw StateError('Not enough stock for ${item.product.name}.');
        }
        await ProductRepository.recordStock(
          _db,
          actor.id,
          item.product.id,
          -item.quantity,
          'sale',
          timestamp,
        );
      }
      await _db.customStatement(
        'DELETE FROM suspended_sales WHERE id = ? AND actor = ?',
        [requestId, actor.id],
      );
      await _db.audit(actor.id, 'sale.complete', requestId, timestamp);
      return _read((await _db.orderDao.getById(requestId))!);
    });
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
      issuer: row.issuer == null
          ? null
          : InvoiceIssuer.fromJson(
              jsonDecode(row.issuer!) as Map<String, dynamic>,
            ),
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
