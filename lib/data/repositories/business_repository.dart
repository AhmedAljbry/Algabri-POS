import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../core/auth/local_session.dart';
import '../../core/constants/app_constants.dart';
import '../../core/models/cart_item_model.dart';
import '../../core/models/order_model.dart';
import '../../core/models/sale_totals.dart';
import '../local/database.dart';
import 'product_repository.dart';
import 'settings_repository.dart';

typedef Customer = ({String id, String name, String? phone});
typedef Expense = ({
  String id,
  String category,
  int amount,
  String currency,
  String notes,
  DateTime date,
});
typedef StockMovement = ({int delta, String reason, DateTime date});
typedef SuspendedSale = ({String id, DateTime date, int itemCount});
typedef BusinessReport = ({
  int revenue,
  int sales,
  int grossCompleted,
  int refunds,
  int refundCount,
  int expenses,
  int grossProfit,
  int stockValue,
  Map<String, int> byPayment,
  Map<String, int> byCashier,
  Map<String, int> byCategory,
  Map<String, int> byProduct,
});

class BusinessRepository {
  BusinessRepository(this._db, this._session);

  final AppDatabase _db;
  final LocalSession _session;
  static const _uuid = Uuid();

  Future<List<String>> categories() async {
    _session.requireUser();
    final rows = await _db
        .customSelect(
          'SELECT name FROM categories UNION SELECT DISTINCT category FROM products',
        )
        .get();
    return {
      ...ASSIGNABLE_CATEGORIES,
      for (final row in rows) row.read<String>('name'),
    }.toList()..sort();
  }

  Future<void> addCategory(String name) async {
    final owner = _session.requireOwner();
    final label = _label(name);
    if ((await categories()).any(
          (value) => value.toLowerCase() == label.toLowerCase(),
        ) ||
        label.toLowerCase() == 'all') {
      throw const FormatException('This category already exists.');
    }
    await _db.transaction(() async {
      await _db.customStatement('INSERT INTO categories(name) VALUES (?)', [
        label,
      ]);
      await _db.audit(owner.id, 'category.create', label, _now);
    });
  }

  Future<List<({String id, String name})>> customerOptions() async {
    _session.requireUser();
    final rows = await _db
        .customSelect(
          'SELECT id, name FROM customers ORDER BY name COLLATE NOCASE',
        )
        .get();
    return [
      for (final row in rows)
        (id: row.read<String>('id'), name: row.read<String>('name')),
    ];
  }

  Future<List<Customer>> customers() async {
    _session.requireOwner();
    final rows = await _db
        .customSelect(
          'SELECT id, name, phone FROM customers ORDER BY name COLLATE NOCASE',
        )
        .get();
    return [
      for (final row in rows)
        (
          id: row.read<String>('id'),
          name: row.read<String>('name'),
          phone: row.readNullable<String>('phone'),
        ),
    ];
  }

  Future<void> saveCustomer(String name, String phone, {String? id}) async {
    final owner = _session.requireOwner();
    final label = _label(name);
    if (phone.trim().length > 40) {
      throw const FormatException('Phone number is too long.');
    }
    final customerId = id ?? _uuid.v4();
    await _db.transaction(() async {
      await _db.customStatement(
        'INSERT INTO customers(id, name, phone, created_at) VALUES (?, ?, ?, ?) '
        'ON CONFLICT(id) DO UPDATE SET name=excluded.name, phone=excluded.phone',
        [customerId, label, phone.trim().isEmpty ? null : phone.trim(), _now],
      );
      await _db.audit(owner.id, 'customer.save', customerId, _now);
    });
  }

  Future<void> removeCustomer(String id) async {
    final owner = _session.requireOwner();
    await _db.transaction(() async {
      await _db.customStatement('DELETE FROM customers WHERE id = ?', [id]);
      await _db.audit(owner.id, 'customer.remove', id, _now);
    });
  }

  Future<List<Expense>> expenses() async {
    _session.requireOwner();
    final rows = await _db
        .customSelect('SELECT * FROM expenses ORDER BY spent_at DESC')
        .get();
    return [
      for (final row in rows)
        (
          id: row.read<String>('id'),
          category: row.read<String>('category'),
          amount: row.read<int>('amount_minor'),
          currency: row.read<String>('currency'),
          notes: row.read<String>('notes'),
          date: DateTime.fromMillisecondsSinceEpoch(row.read<int>('spent_at')),
        ),
    ];
  }

  Future<void> addExpense(
    String category,
    int amount,
    String notes,
    DateTime date,
  ) async {
    final owner = _session.requireOwner();
    final label = _label(category);
    if (amount <= 0 || notes.length > 500) {
      throw const FormatException('Check the amount and notes.');
    }
    final currency = (await SettingsRepository(
      _db,
      _session,
    ).saleSettings()).currency;
    final id = _uuid.v4();
    await _db.transaction(() async {
      await _db.customStatement(
        'INSERT INTO expenses(id, category, amount_minor, currency, notes, spent_at) VALUES (?, ?, ?, ?, ?, ?)',
        [
          id,
          label,
          amount,
          currency,
          notes.trim(),
          date.millisecondsSinceEpoch,
        ],
      );
      await _db.audit(owner.id, 'expense.create', id, _now);
    });
  }

  Future<void> adjustStock(
    String id,
    int adjustment, {
    required bool restock,
  }) async {
    final owner = _session.requireOwner();
    if (adjustment == 0 || (restock && adjustment < 0)) {
      throw const FormatException('Check the quantity.');
    }
    final reason = restock ? 'restock' : 'adjustment';
    await _db.transaction(() async {
      final product = await _db.productDao.getById(id);
      final newStock = (product?.stockQty ?? 0) + adjustment;
      if (product == null ||
          product.isDeleted ||
          newStock < 0 ||
          newStock > 1000000) {
        throw StateError('Stock adjustment is out of range.');
      }
      await _db.productDao.updateProduct(
        ProductsCompanion(
          id: Value(id),
          stockQty: Value(newStock),
          updatedAt: Value(_now),
        ),
      );
      await ProductRepository.recordStock(
        _db,
        owner.id,
        id,
        adjustment,
        reason,
        _now,
      );
      await _db.audit(owner.id, 'stock.$reason', id, _now);
    });
  }

  Future<List<StockMovement>> stockMovements(String productId) async {
    _session.requireOwner();
    final rows = await _db
        .customSelect(
          'SELECT delta, reason, created_at FROM stock_movements WHERE product_id = ? ORDER BY id DESC',
          variables: [Variable.withString(productId)],
        )
        .get();
    return [
      for (final row in rows)
        (
          delta: row.read<int>('delta'),
          reason: row.read<String>('reason'),
          date: DateTime.fromMillisecondsSinceEpoch(
            row.read<int>('created_at'),
          ),
        ),
    ];
  }

  Future<String?> refundReference(String orderId) async {
    final owner = _session.requireUser();
    final sale = await _db.orderDao.getById(orderId);
    if (sale == null || (!owner.isOwner && sale.cashierId != owner.id)) {
      return null;
    }
    final row = await _db
        .customSelect(
          'SELECT reference FROM refunds WHERE order_id = ?',
          variables: [Variable.withString(orderId)],
        )
        .getSingleOrNull();
    return row?.read<String>('reference');
  }

  Future<String> refund(String orderId, String reason) {
    final owner = _session.requireOwner();
    final note = _label(reason);
    return _db.transaction(() async {
      final sale = await _db.orderDao.getById(orderId);
      if (sale == null) throw StateError('Sale does not exist.');
      if (await refundReference(orderId) != null) {
        throw StateError('Sale has already been refunded.');
      }
      final number = await _db.settingsDao.getNextInvoiceNumber();
      final reference = 'RTN-${number.toString().padLeft(3, '0')}';
      await _db.customStatement(
        'INSERT INTO refunds(order_id, reference, reason, actor, created_at) VALUES (?, ?, ?, ?, ?)',
        [orderId, reference, note, owner.id, _now],
      );
      for (final item in await _db.orderDao.getItemsForOrder(orderId)) {
        final product = await _db.productDao.getById(item.productId);
        if (product == null) continue;
        await _db.productDao.updateProduct(
          ProductsCompanion(
            id: Value(product.id),
            stockQty: Value(product.stockQty + item.quantity),
            updatedAt: Value(_now),
          ),
        );
        await ProductRepository.recordStock(
          _db,
          owner.id,
          product.id,
          item.quantity,
          'return',
          _now,
        );
      }
      await _db.audit(owner.id, 'sale.refund', orderId, _now);
      return reference;
    });
  }

  Future<void> suspend(String id, List<CartItem> items) async {
    final user = _session.requireUser();
    if (items.isEmpty || items.length > 500) {
      throw const FormatException('The sale is empty or too large.');
    }
    final payload = jsonEncode([
      for (final line in items)
        {
          'id': line.product.id,
          'quantity': line.quantity,
          'discount': line.discountMinor,
        },
    ]);
    await _db.customStatement(
      'INSERT INTO suspended_sales(id, actor, payload, created_at) VALUES (?, ?, ?, ?) '
      'ON CONFLICT(id) DO UPDATE SET payload = excluded.payload WHERE actor = excluded.actor',
      [id, user.id, payload, _now],
    );
  }

  Future<List<SuspendedSale>> suspended() async {
    final user = _session.requireUser();
    final rows = await _db
        .customSelect(
          'SELECT id, payload, created_at FROM suspended_sales WHERE actor = ? ORDER BY created_at DESC',
          variables: [Variable.withString(user.id)],
        )
        .get();
    return [
      for (final row in rows)
        (
          id: row.read<String>('id'),
          date: DateTime.fromMillisecondsSinceEpoch(
            row.read<int>('created_at'),
          ),
          itemCount: (jsonDecode(row.read<String>('payload')) as List).length,
        ),
    ];
  }

  Future<List<CartItem>> resume(String id) async {
    final user = _session.requireUser();
    final row = await _db
        .customSelect(
          'SELECT payload FROM suspended_sales WHERE id = ? AND actor = ?',
          variables: [Variable.withString(id), Variable.withString(user.id)],
        )
        .getSingleOrNull();
    if (row == null) throw StateError('Suspended sale does not exist.');
    final result = <CartItem>[];
    for (final item in jsonDecode(row.read<String>('payload')) as List) {
      final product = await ProductRepository(
        _db,
        _session,
      ).getById(item['id'] as String);
      final quantity = item['quantity'] as int;
      if (product == null || product.stockQty < quantity) {
        throw StateError('Stock changed for a suspended item.');
      }
      result.add(
        CartItem(
          product: product,
          quantity: quantity,
          discountMinor: (item['discount'] as int).clamp(
            0,
            toMinor(product.price) * quantity,
          ),
        ),
      );
    }
    return result;
  }

  Future<void> discardSuspended(String id) async {
    final user = _session.requireUser();
    await _db.customStatement(
      'DELETE FROM suspended_sales WHERE id = ? AND actor = ?',
      [id, user.id],
    );
  }

  Future<BusinessReport> report(
    DateTime start,
    DateTime end,
    String currency,
  ) async {
    _session.requireOwner();
    final from = start.millisecondsSinceEpoch;
    final to = end.millisecondsSinceEpoch;
    final payments = <String, int>{};
    final cashiers = <String, int>{};
    final categories = <String, int>{};
    final products = <String, int>{};
    int revenue = 0,
        count = 0,
        refunds = 0,
        refundCount = 0,
        costs = 0,
        grossCompleted = 0;
    final events = await _db
        .customSelect(
          '''
      SELECT o.*, 1 AS direction FROM orders o WHERE o.created_at >= ? AND o.created_at < ?
      UNION ALL
      SELECT o.*, -1 AS direction FROM refunds r INNER JOIN orders o ON o.id = r.order_id
      WHERE r.created_at >= ? AND r.created_at < ?
    ''',
          variables: [
            Variable.withInt(from),
            Variable.withInt(to),
            Variable.withInt(from),
            Variable.withInt(to),
          ],
        )
        .get();
    for (final row in events) {
      final issuer = row.readNullable<String>('issuer');
      final info = issuer == null
          ? null
          : InvoiceIssuer.fromJson(jsonDecode(issuer) as Map<String, dynamic>);
      if ((info?.currency ?? 'SAR') != currency) continue;
      final direction = row.read<int>('direction');
      final subtotal =
          row.readNullable<int>('subtotal_minor') ??
          toMinor(row.read<double>('subtotal'));
      revenue += subtotal * direction;
      final total =
          row.readNullable<int>('total_minor') ??
          toMinor(row.read<double>('total'));
      if (direction == 1) {
        count++;
        grossCompleted += total;
      } else {
        refunds += total;
        refundCount++;
      }
      _bump(payments, row.read<String>('payment_method'), total * direction);
      _bump(cashiers, row.read<String>('cashier_name'), total * direction);
      final items = await _db
          .customSelect(
            '''
        SELECT i.*, c.cost_minor, c.category FROM order_items i
        LEFT JOIN sale_item_costs c ON i.id = c.item_id WHERE i.order_id = ?
      ''',
            variables: [Variable.withString(row.read<String>('id'))],
          )
          .get();
      int lineWeight(QueryRow item) =>
          item.readNullable<int>('subtotal_minor') ??
          toMinor(item.read<double>('subtotal'));
      final totalWeight = items.fold(0, (sum, item) => sum + lineWeight(item));
      var weight = 0;
      var allocated = 0;
      for (final item in items) {
        final qty = item.read<int>('quantity');
        costs += (item.readNullable<int>('cost_minor') ?? 0) * qty * direction;
        weight += lineWeight(item);
        final cumulative = totalWeight == 0
            ? 0
            : ((BigInt.from(subtotal) * BigInt.from(weight)) ~/
                      BigInt.from(totalWeight))
                  .toInt();
        _bump(
          categories,
          item.readNullable<String>('category') ?? 'Unclassified',
          (cumulative - allocated) * direction,
        );
        allocated = cumulative;
        _bump(products, item.read<String>('product_name'), qty * direction);
      }
    }
    final spent = (await expenses())
        .where(
          (entry) =>
              entry.currency == currency &&
              !entry.date.isBefore(start) &&
              entry.date.isBefore(end),
        )
        .fold(0, (sum, entry) => sum + entry.amount);
    final stock = (await _db.productDao.getAllActive()).fold(
      0,
      (sum, product) => sum + product.costMinor * product.stockQty,
    );
    return (
      revenue: revenue,
      sales: count,
      grossCompleted: grossCompleted,
      refunds: refunds,
      refundCount: refundCount,
      expenses: spent,
      grossProfit: revenue - costs,
      stockValue: stock,
      byPayment: payments,
      byCashier: cashiers,
      byCategory: categories,
      byProduct: products,
    );
  }

  static void _bump(Map<String, int> values, String key, int amount) =>
      values.update(key, (value) => value + amount, ifAbsent: () => amount);

  static String _label(String value) {
    final text = value.trim();
    if (text.isEmpty || text.length > 100) {
      throw const FormatException('Enter 1 to 100 characters.');
    }
    return text;
  }

  int get _now => DateTime.now().millisecondsSinceEpoch;
}
