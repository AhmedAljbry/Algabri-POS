import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';

import '../local/database.dart';
import '../local/daos/cashier_dao.dart';
import '../local/daos/order_dao.dart';
import '../local/daos/product_dao.dart';
import '../local/daos/settings_dao.dart';
import '../remote/cashier_remote.dart';
import '../remote/order_remote.dart';
import '../remote/product_remote.dart';

class SyncRepository {
  final ProductDao _productDao;
  final CashierDao _cashierDao;
  final OrderDao _orderDao;
  final SettingsDao _settingsDao;
  final ProductRemote _productRemote;
  final CashierRemote _cashierRemote;
  final OrderRemote _orderRemote;

  SyncRepository({
    required AppDatabase db,
    required ProductRemote productRemote,
    required CashierRemote cashierRemote,
    required OrderRemote orderRemote,
  })  : _productDao = db.productDao,
        _cashierDao = db.cashierDao,
        _orderDao = db.orderDao,
        _settingsDao = db.settingsDao,
        _productRemote = productRemote,
        _cashierRemote = cashierRemote,
        _orderRemote = orderRemote;

  // ─── Products ─────────────────────────────────────────────────────────────

  /// Pull all products from the server and merge into local DB (LWW by updated_at).
  Future<void> pullProducts() async {
    try {
      final lastPulledAt = await _getLastPulledAt('last_pulled_at');
      final remoteProducts = await _productRemote.fetchAll(since: lastPulledAt);
      debugPrint(
        '[SyncRepository] Pulled ${remoteProducts.length} products from server',
      );

      for (final remote in remoteProducts) {
        final id = remote['id'] as String;
        final localProduct = await _productDao.getById(id);
        final createdAt = _parseTimestamp(remote['created_at']);
        final remoteUpdatedAt = _parseTimestamp(remote['updated_at']);
        final imageFilename = remote['image_filename'] as String?;
        final imageUrl = remote['image_url'] as String?;

        // LWW: skip if local copy is already up-to-date or newer.
        if (localProduct != null && localProduct.updatedAt >= remoteUpdatedAt) {
          continue;
        }

        // Single idempotent upsert for both insert and update paths.
        await _productDao.upsertProduct(ProductsCompanion.insert(
          id: id,
          name: remote['name'] as String,
          price: _toDouble(remote['price']),
          category: remote['category'] as String,
          stockQty: Value(_toInt(remote['stock_qty'])),
          barcode: Value(remote['barcode'] as String?),
          imageFilename: Value(imageFilename),
          imageUrl: Value(imageUrl),
          isDeleted: Value(remote['is_deleted'] as bool? ?? false),
          isSynced: const Value(true),
          createdAt: createdAt,
          updatedAt: remoteUpdatedAt,
        ));
      }

      await _settingsDao.setValue(
        'last_pulled_at',
        DateTime.now().millisecondsSinceEpoch.toString(),
      );
    } catch (e) {
      debugPrint('[SyncRepository] pullProducts error: $e');
      rethrow;
    }
  }

  // ─── Cashiers ─────────────────────────────────────────────────────────────

  /// Pull all cashiers from the server and merge into local DB (LWW by updated_at).
  Future<void> pullCashiers() async {
    try {
      final lastPulledAt = await _getLastPulledAt('last_cashier_pulled_at');
      final remoteCashiers = await _cashierRemote.fetchAll(since: lastPulledAt);
      debugPrint(
        '[SyncRepository] Pulled ${remoteCashiers.length} cashiers from server',
      );

      for (final remote in remoteCashiers) {
        final id = remote['id'] as String;
        final localCashier = await _cashierDao.getById(id);
        final remoteUpdatedAt = _parseTimestamp(remote['updated_at']);
        final createdAt = _parseTimestamp(remote['created_at']);

        if (localCashier == null) {
          await _cashierDao.upsertCashier(CashierProfilesCompanion.insert(
            id: id,
            name: remote['name'] as String,
            pinHash: remote['pin_hash'] as String,
            pinSalt: remote['pin_salt'] as String,
            isActive: Value(remote['is_active'] as bool? ?? true),
            createdAt: createdAt,
            updatedAt: remoteUpdatedAt,
          ));
          continue;
        }

        if (remoteUpdatedAt > localCashier.updatedAt) {
          await _cashierDao.upsertCashier(CashierProfilesCompanion(
            id: Value(id),
            name: Value(remote['name'] as String),
            pinHash: Value(remote['pin_hash'] as String),
            pinSalt: Value(remote['pin_salt'] as String),
            isActive: Value(remote['is_active'] as bool? ?? true),
            createdAt: Value(createdAt),
            updatedAt: Value(remoteUpdatedAt),
          ));
        }
      }

      await _settingsDao.setValue(
        'last_cashier_pulled_at',
        DateTime.now().millisecondsSinceEpoch.toString(),
      );
    } catch (e) {
      debugPrint('[SyncRepository] pullCashiers error: $e');
      rethrow;
    }
  }

  // ─── Orders ───────────────────────────────────────────────────────────────

  /// Pull all orders (and their items) from the server and merge into local DB.
  /// Uses created_at for incremental sync. Orders are immutable so we only
  /// insert new ones that don't exist locally yet.
  Future<void> pullOrders() async {
    try {
      final lastPulledAt = await _getLastPulledAt('last_order_pulled_at');
      final remoteOrders =
          await _orderRemote.fetchAllOrders(since: lastPulledAt);
      debugPrint(
        '[SyncRepository] Pulled ${remoteOrders.length} orders from server',
      );

      if (remoteOrders.isEmpty) return;

      // Collect all order IDs to fetch their items in one batch.
      final orderIds =
          remoteOrders.map((o) => o['id'] as String).toList();
      final remoteItems = await _orderRemote.fetchOrderItems(orderIds);

      // Group items by order_id for efficient lookup.
      final itemsByOrderId = <String, List<Map<String, dynamic>>>{};
      for (final item in remoteItems) {
        final orderId = item['order_id'] as String;
        itemsByOrderId.putIfAbsent(orderId, () => []).add(item);
      }

      for (final remote in remoteOrders) {
        final id = remote['id'] as String;
        final createdAt = _parseTimestamp(remote['created_at']);

        // Skip if this order already exists locally.
        final existingOrder = await _orderDao.getById(id);
        if (existingOrder != null) continue;

        // Upsert the order (Supabase has no is_synced column,
        // but locally we mark pulled orders as synced).
        await _orderDao.upsertOrder(OrdersCompanion(
          id: Value(id),
          invoiceNumber: Value(remote['invoice_number'] as String),
          cashierName: Value(remote['cashier_name'] as String),
          subtotal: Value(_toDouble(remote['subtotal'])),
          taxAmount: Value(_toDouble(remote['tax_amount'])),
          total: Value(_toDouble(remote['total'])),
          paymentMethod: Value(remote['payment_method'] as String),
          amountReceived: Value(remote['amount_received'] != null
              ? _toDouble(remote['amount_received'])
              : null),
          changeAmount: Value(remote['change_amount'] != null
              ? _toDouble(remote['change_amount'])
              : null),
          previousHash: Value(
              remote['previous_hash'] as String? ?? '0'),
          isSynced: const Value(true),
          createdAt: Value(createdAt),
        ));

        // Upsert order items.
        final items = itemsByOrderId[id] ?? [];
        for (final item in items) {
          await _orderDao.upsertOrderItem(OrderItemsCompanion(
            id: Value(item['id'] as String),
            orderId: Value(id),
            productId: Value(item['product_id'] as String),
            productName: Value(item['product_name'] as String),
            productPrice: Value(_toDouble(item['product_price'])),
            quantity: Value(_toInt(item['quantity'])),
            subtotal: Value(_toDouble(item['subtotal'])),
          ));
        }
      }

      await _settingsDao.setValue(
        'last_order_pulled_at',
        DateTime.now().millisecondsSinceEpoch.toString(),
      );
    } catch (e) {
      debugPrint('[SyncRepository] pullOrders error: $e');
      rethrow;
    }
  }

  // ─── Helpers ──────────────────────────────────────────────────────────────

  Future<int?> _getLastPulledAt(String key) async {
    final value = await _settingsDao.getValue(key);
    return int.tryParse(value ?? '');
  }

  int _parseTimestamp(dynamic value) {
    if (value is int) return value;
    if (value is String) {
      return DateTime.parse(value).millisecondsSinceEpoch;
    }
    if (value is DateTime) {
      return value.millisecondsSinceEpoch;
    }
    throw FormatException('Unsupported timestamp value: $value');
  }

  double _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return double.parse(value.toString());
  }

  int _toInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.parse(value.toString());
  }
}
