import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';

import '../local/database.dart';
import '../local/daos/cashier_dao.dart';
import '../local/daos/product_dao.dart';
import '../local/daos/settings_dao.dart';
import '../remote/cashier_remote.dart';
import '../remote/product_remote.dart';

class SyncRepository {
  final ProductDao _productDao;
  final CashierDao _cashierDao;
  final SettingsDao _settingsDao;
  final ProductRemote _productRemote;
  final CashierRemote _cashierRemote;

  SyncRepository({
    required AppDatabase db,
    required ProductRemote productRemote,
    required CashierRemote cashierRemote,
  })  : _productDao = db.productDao,
        _cashierDao = db.cashierDao,
        _settingsDao = db.settingsDao,
        _productRemote = productRemote,
        _cashierRemote = cashierRemote;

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

        if (localProduct == null) {
          await _productDao.insertProduct(ProductsCompanion.insert(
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
          continue;
        }

        if (remoteUpdatedAt > localProduct.updatedAt) {
          await _productDao.updateProduct(ProductsCompanion(
            id: Value(id),
            name: Value(remote['name'] as String),
            price: Value(_toDouble(remote['price'])),
            category: Value(remote['category'] as String),
            stockQty: Value(_toInt(remote['stock_qty'])),
            barcode: Value(remote['barcode'] as String?),
            imageFilename: Value(imageFilename),
            imageUrl: Value(imageUrl),
            isDeleted: Value(remote['is_deleted'] as bool? ?? false),
            isSynced: const Value(true),
            updatedAt: Value(remoteUpdatedAt),
          ));
        }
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
