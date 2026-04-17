import 'dart:async';
import 'dart:convert';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../data/local/database.dart';
import '../data/local/daos/cashier_dao.dart';
import '../data/local/daos/order_dao.dart';
import '../data/local/daos/product_dao.dart';
import '../data/local/daos/settings_dao.dart';
import '../data/local/daos/sync_dao.dart';
import '../data/remote/cashier_remote.dart';
import '../data/remote/order_remote.dart';
import '../data/remote/product_remote.dart';
import '../data/remote/supabase_config.dart';
import '../data/repositories/sync_repository.dart';
import 'product_image_service.dart';

enum SyncStatus { synced, syncing, pending, offline, error }

class SyncSnapshot {
  static const Object _unset = Object();

  final SyncStatus status;
  final int pendingOperations;
  final int pendingOrders;
  final int failedOperations;
  final DateTime? lastSyncAt;
  final String? lastError;
  final bool isOnline;
  final bool hasCloudSession;

  const SyncSnapshot({
    this.status = SyncStatus.synced,
    this.pendingOperations = 0,
    this.pendingOrders = 0,
    this.failedOperations = 0,
    this.lastSyncAt,
    this.lastError,
    this.isOnline = true,
    this.hasCloudSession = false,
  });

  SyncSnapshot copyWith({
    SyncStatus? status,
    int? pendingOperations,
    int? pendingOrders,
    int? failedOperations,
    Object? lastSyncAt = _unset,
    Object? lastError = _unset,
    bool? isOnline,
    bool? hasCloudSession,
  }) {
    return SyncSnapshot(
      status: status ?? this.status,
      pendingOperations: pendingOperations ?? this.pendingOperations,
      pendingOrders: pendingOrders ?? this.pendingOrders,
      failedOperations: failedOperations ?? this.failedOperations,
      lastSyncAt: identical(lastSyncAt, _unset)
          ? this.lastSyncAt
          : lastSyncAt as DateTime?,
      lastError: identical(lastError, _unset)
          ? this.lastError
          : lastError as String?,
      isOnline: isOnline ?? this.isOnline,
      hasCloudSession: hasCloudSession ?? this.hasCloudSession,
    );
  }
}

class SyncService {
  final SyncDao _syncDao;
  final OrderDao _orderDao;
  final ProductDao _productDao;
  final CashierDao _cashierDao;
  final SettingsDao _settingsDao;
  final ProductRemote _productRemote;
  final OrderRemote _orderRemote;
  final CashierRemote _cashierRemote;
  final SyncRepository _syncRepository;

  bool _isSyncing = false;
  bool _isOnline = true;
  bool _started = false;
  bool _backfillDone = false; // Ensures backfill runs at most once per lifecycle.

  Timer? _periodicTimer;
  Timer? _syncDebounceTimer;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  StreamSubscription<List<SyncQueueEntry>>? _queueSubscription;

  final _snapshotController = StreamController<SyncSnapshot>.broadcast();
  SyncSnapshot _snapshot = const SyncSnapshot();

  Stream<SyncSnapshot> get snapshotStream => _snapshotController.stream;
  SyncSnapshot get currentSnapshot => _snapshot;

  SyncService({
    required AppDatabase db,
    required SyncDao syncDao,
    required ProductRemote productRemote,
    required OrderRemote orderRemote,
    required CashierRemote cashierRemote,
    required SyncRepository syncRepository,
  })  : _syncDao = syncDao,
        _orderDao = db.orderDao,
        _productDao = db.productDao,
        _cashierDao = db.cashierDao,
        _settingsDao = db.settingsDao,
        _productRemote = productRemote,
        _orderRemote = orderRemote,
        _cashierRemote = cashierRemote,
        _syncRepository = syncRepository;

  Future<void> start() async {
    if (_started) {
      _emitSnapshot(_composeSnapshot());
      return;
    }
    _started = true;

    await _normalizeLegacyProductIds();
    if (!_backfillDone) {
      _backfillDone = true;
      await _backfillUnsyncedProducts();
      await _backfillUnsyncedCashiers();
    }

    final lastSyncAtValue = await _settingsDao.getValue('last_sync_at');
    final lastError = await _settingsDao.getValue('last_sync_error');
    final initialEntries = await _syncDao.getAllEntries();
    final initialConnectivity = await Connectivity().checkConnectivity();

    _isOnline = _hasConnection(initialConnectivity);
    _snapshot = _snapshot.copyWith(
      lastSyncAt: _parseDate(lastSyncAtValue),
      lastError: (lastError == null || lastError.isEmpty) ? null : lastError,
      isOnline: _isOnline,
      hasCloudSession: _hasCloudSession,
    );
    _refreshSnapshotFromEntries(initialEntries);

    _queueSubscription = _syncDao.watchAllEntries().listen(
      _handleQueueEntriesChanged,
    );
    _connectivitySubscription = Connectivity().onConnectivityChanged.listen(
      (results) => _handleConnectivityChanged(_hasConnection(results)),
    );
    _restartPeriodicSync();

    if (_shouldAutoSync) {
      _scheduleSync(const Duration(milliseconds: 200));
    }
  }

  Future<void> syncAll({bool retryFailed = false}) async {
    if (_isSyncing || !_isOnline) {
      _emitSnapshot(_composeSnapshot());
      return;
    }
    if (!_hasCloudSession) {
      _emitSnapshot(
        _composeSnapshot(
          lastError: 'Owner login required to upload pending data.',
        ),
      );
      return;
    }

    _isSyncing = true;
    _emitSnapshot(_composeSnapshot(lastError: null));

    try {
      if (retryFailed) {
        await _syncDao.resetFailedEntries();
      }

      final pendingEntries = await _syncDao.getPendingEntries();
      final allEntries = await _syncDao.getAllEntries();
      final processedIds = <int>{};

      for (final entry in pendingEntries) {
        if (processedIds.contains(entry.id)) continue;

        try {
          if (entry.targetTable == 'orders') {
            final removedIds = await _processOrderEntry(
              entry,
              pendingEntries,
              allEntries,
            );
            processedIds.addAll(removedIds);
            continue;
          }

          if (entry.targetTable == 'order_items') {
            continue;
          }

          if (entry.targetTable == 'products') {
            await _processProductEntry(entry);
            await _syncDao.removeEntry(entry.id);

            final hasQueuedEntries = await _syncDao.hasQueuedRecord(
              'products',
              entry.recordId,
            );
            if (!hasQueuedEntries) {
              await _productDao.setProductSynced(entry.recordId, true);
            }
          }

          if (entry.targetTable == 'cashier_profiles') {
            await _cashierRemote.upsertCashier(
              Map<String, dynamic>.from(jsonDecode(entry.payload) as Map),
            );
            await _syncDao.removeEntry(entry.id);
          }
        } catch (e) {
          debugPrint('[SyncService] Error processing entry ${entry.id}: $e');
          await _syncDao.markAttempt(entry.id, e.toString());
        }
      }

      await _syncRepository.pullProducts();
      await _syncRepository.pullCashiers();
      await _syncRepository.pullOrders();

      final completedAt = DateTime.now();
      await _settingsDao.setValue(
        'last_sync_at',
        completedAt.millisecondsSinceEpoch.toString(),
      );
      await _settingsDao.setValue('last_sync_error', '');
      _emitSnapshot(
        _composeSnapshot(
          lastSyncAt: completedAt,
          lastError: null,
        ),
      );
    } catch (e) {
      debugPrint('[SyncService] syncAll error: $e');
      final errorMessage = e.toString();
      await _settingsDao.setValue('last_sync_error', errorMessage);
      _emitSnapshot(_composeSnapshot(lastError: errorMessage));
    } finally {
      _isSyncing = false;
      final entries = await _syncDao.getAllEntries();
      _refreshSnapshotFromEntries(entries);
    }
  }

  Future<Set<int>> _processOrderEntry(
    SyncQueueEntry entry,
    List<SyncQueueEntry> pendingEntries,
    List<SyncQueueEntry> allEntries,
  ) async {
    final entryPayload =
        Map<String, dynamic>.from(jsonDecode(entry.payload) as Map);
    final orderId = entryPayload['id'] as String;

    List<Map<String, dynamic>> itemPayloads = [];
    final inlineItems = entryPayload.remove('items');
    if (inlineItems is List) {
      itemPayloads = inlineItems
          .map((item) => Map<String, dynamic>.from(item as Map))
          .toList();
    }

    final relatedPendingItemEntries = pendingEntries
        .where(
          (queuedEntry) =>
              queuedEntry.targetTable == 'order_items' &&
              _getOrderIdFromPayload(queuedEntry.payload) == orderId,
        )
        .toList();

    if (itemPayloads.isEmpty) {
      itemPayloads = relatedPendingItemEntries
          .map((queuedEntry) => Map<String, dynamic>.from(
                jsonDecode(queuedEntry.payload) as Map,
              ))
          .toList();
    }

    await _orderRemote.insertOrderWithItems(entryPayload, itemPayloads);

    final relatedEntries = allEntries
        .where(
          (queuedEntry) =>
              (queuedEntry.targetTable == 'orders' &&
                  queuedEntry.recordId == orderId) ||
              (queuedEntry.targetTable == 'order_items' &&
                  _getOrderIdFromPayload(queuedEntry.payload) == orderId),
        )
        .toList();

    for (final relatedEntry in relatedEntries) {
      await _syncDao.removeEntry(relatedEntry.id);
    }

    await _orderDao.setOrderSynced(orderId, true);
    return relatedEntries.map((queuedEntry) => queuedEntry.id).toSet();
  }

  Future<void> _processProductEntry(SyncQueueEntry entry) async {
    final payload = Map<String, dynamic>.from(
      jsonDecode(entry.payload) as Map,
    );

    switch (entry.action) {
      case 'INSERT':
      case 'UPDATE':
        final now = DateTime.now().millisecondsSinceEpoch;
        
        String? imageUrl = payload['image_url'] as String?;
        final imageFilename = payload['image_filename'] as String?;

        if (imageUrl == null && imageFilename != null) {
          try {
            final imageService = ProductImageService();
            imageUrl = await imageService.uploadToSupabase(imageFilename);
            await _productDao.updateProduct(ProductsCompanion(
              id: Value(payload['id'] as String),
              imageUrl: Value(imageUrl),
            ));
          } catch (e) {
            debugPrint('[SyncService] Failed to upload product image: $e');
          }
        }

        final upsertPayload = {
          ...payload,
          'is_deleted': false,
          'created_at': payload['created_at'] ?? now,
          'updated_at': payload['updated_at'] ?? now,
          if (imageUrl != null) 'image_url': imageUrl,
        };
        await _productRemote.upsertProduct(upsertPayload);
        break;
      case 'DELETE':
        await _productRemote.softDeleteProduct(payload['id'] as String);
        break;
      case 'DECREMENT':
        await _productRemote.decrementStock(
          payload['id'] as String,
          payload['amount'] as int,
        );
        break;
    }
  }

  void _handleQueueEntriesChanged(List<SyncQueueEntry> entries) {
    final previousPending = _snapshot.pendingOperations;
    _refreshSnapshotFromEntries(entries);

    final pendingIncreased = _snapshot.pendingOperations > previousPending;
    if (pendingIncreased && _shouldAutoSync) {
      _scheduleSync();
    }
  }

  void _handleConnectivityChanged(bool isOnline) {
    _isOnline = isOnline;
    _emitSnapshot(_composeSnapshot());
    if (isOnline && _shouldAutoSync) {
      _scheduleSync(Duration.zero);
    }
  }

  void _refreshSnapshotFromEntries(List<SyncQueueEntry> entries) {
    final pendingEntries = entries
        .where((entry) => entry.attempts < 5)
        .toList();
    final failedEntries = entries
        .where((entry) => entry.attempts >= 5)
        .toList();
    final latestFailedError = failedEntries.isEmpty
        ? null
        : failedEntries.last.lastError;

    _emitSnapshot(
      _composeSnapshot(
        pendingOperations: pendingEntries.length,
        pendingOrders: pendingEntries
            .where((entry) => entry.targetTable == 'orders')
            .length,
        failedOperations: failedEntries.length,
        lastError: latestFailedError ?? SyncSnapshot._unset,
      ),
    );
  }

  Future<void> _normalizeLegacyProductIds() async {
    final products = await _productDao.getAllRows();
    final replacements = <String, String>{};

    for (final product in products) {
      if (_isUuid(product.id)) continue;
      replacements[product.id] = const Uuid().v4();
    }

    if (replacements.isEmpty) return;

    for (final entry in await _syncDao.getAllEntries()) {
      final updated = _rewriteQueueEntry(entry, replacements);
      if (updated != null) {
        await _syncDao.updateEntry(
          entry.id,
          recordId: updated.recordId,
          payload: updated.payload,
        );
      }
    }

    for (final replacement in replacements.entries) {
      await _orderDao.replaceProductIdReferences(
        replacement.key,
        replacement.value,
      );
      await _productDao.replaceProductId(
        replacement.key,
        replacement.value,
      );
    }
  }

  Future<void> _backfillUnsyncedProducts() async {
    final unsyncedProducts = await _productDao.getUnsyncedProducts();

    for (final product in unsyncedProducts) {
      final alreadyQueued = await _syncDao.hasQueuedRecord(
        'products',
        product.id,
      );
      if (alreadyQueued) continue;

      await _syncDao.addToQueue(SyncQueueCompanion.insert(
        targetTable: 'products',
        recordId: product.id,
        action: 'INSERT',
        payload: jsonEncode({
          'id': product.id,
          'name': product.name,
          'price': product.price,
          'category': product.category,
          'stock_qty': product.stockQty,
          'barcode': product.barcode,
          'image_filename': product.imageFilename,
          'image_url': product.imageUrl,
          'is_deleted': product.isDeleted,
          'created_at': product.createdAt,
          'updated_at': product.updatedAt,
        }),
        priority: 3,
        createdAt: DateTime.now().millisecondsSinceEpoch,
      ));
    }
  }

  /// Backfills any local cashiers that don't yet have a sync queue entry,
  /// so they get pushed to the cloud on the next sync cycle.
  Future<void> _backfillUnsyncedCashiers() async {
    final allCashiers = await _cashierDao.getAllCashiersForSync();

    for (final cashier in allCashiers) {
      final alreadyQueued = await _syncDao.hasQueuedRecord(
        'cashier_profiles',
        cashier.id,
      );
      if (alreadyQueued) continue;

      await _syncDao.addToQueue(SyncQueueCompanion.insert(
        targetTable: 'cashier_profiles',
        recordId: cashier.id,
        action: 'INSERT',
        payload: jsonEncode({
          'id': cashier.id,
          'name': cashier.name,
          'pin_hash': cashier.pinHash,
          'pin_salt': cashier.pinSalt,
          'is_active': cashier.isActive,
          'created_at': cashier.createdAt,
          'updated_at': cashier.updatedAt,
        }),
        priority: 5,
        createdAt: DateTime.now().millisecondsSinceEpoch,
      ));
    }
  }

  _UpdatedQueueEntry? _rewriteQueueEntry(
    SyncQueueEntry entry,
    Map<String, String> replacements,
  ) {
    String recordId = entry.recordId;
    var changed = false;
    final decoded = jsonDecode(entry.payload);

    dynamic rewrite(dynamic value) {
      if (value is List) {
        return value.map(rewrite).toList();
      }
      if (value is Map) {
        final updatedMap = <String, dynamic>{};
        for (final mapEntry in value.entries) {
          final key = mapEntry.key.toString();
          var child = rewrite(mapEntry.value);
          if ((key == 'id' || key == 'product_id') &&
              child is String &&
              replacements.containsKey(child)) {
            child = replacements[child]!;
            changed = true;
          }
          updatedMap[key] = child;
        }
        return updatedMap;
      }
      return value;
    }

    final payload = rewrite(decoded);

    if (entry.targetTable == 'products' && replacements.containsKey(recordId)) {
      recordId = replacements[recordId]!;
      changed = true;
    }

    if (!changed) return null;
    return _UpdatedQueueEntry(
      recordId: recordId,
      payload: jsonEncode(payload),
    );
  }

  SyncSnapshot _composeSnapshot({
    int? pendingOperations,
    int? pendingOrders,
    int? failedOperations,
    Object? lastSyncAt = SyncSnapshot._unset,
    Object? lastError = SyncSnapshot._unset,
  }) {
    final nextSnapshot = _snapshot.copyWith(
      pendingOperations: pendingOperations,
      pendingOrders: pendingOrders,
      failedOperations: failedOperations,
      lastSyncAt: lastSyncAt,
      lastError: lastError,
      isOnline: _isOnline,
      hasCloudSession: _hasCloudSession,
    );

    return nextSnapshot.copyWith(
      status: _deriveStatus(nextSnapshot),
    );
  }

  SyncStatus _deriveStatus(SyncSnapshot snapshot) {
    if (!snapshot.isOnline) return SyncStatus.offline;
    if (snapshot.failedOperations > 0) return SyncStatus.error;
    if (_isSyncing) return SyncStatus.syncing;
    if (snapshot.pendingOperations > 0) return SyncStatus.pending;
    return SyncStatus.synced;
  }

  void _scheduleSync([Duration delay = const Duration(seconds: 1)]) {
    if (!_shouldAutoSync) return;

    _syncDebounceTimer?.cancel();
    _syncDebounceTimer = Timer(delay, () {
      unawaited(syncAll());
    });
  }

  void _restartPeriodicSync() {
    _periodicTimer?.cancel();
    _periodicTimer = Timer.periodic(
      const Duration(seconds: 60),
      (_) => syncAll(),
    );
  }

  bool get _shouldAutoSync =>
      _started && _isOnline && _hasCloudSession;

  bool get _hasCloudSession =>
      SupabaseConfig.isConfigured &&
      SupabaseConfig.client.auth.currentSession != null;

  bool _hasConnection(List<ConnectivityResult> results) {
    return results.any((result) => result != ConnectivityResult.none);
  }

  DateTime? _parseDate(String? value) {
    final milliseconds = int.tryParse(value ?? '');
    if (milliseconds == null) return null;
    return DateTime.fromMillisecondsSinceEpoch(milliseconds);
  }

  String? _getOrderIdFromPayload(String payloadJson) {
    try {
      final payload = jsonDecode(payloadJson) as Map<String, dynamic>;
      return payload['order_id'] as String?;
    } catch (_) {
      return null;
    }
  }

  bool _isUuid(String value) {
    final uuidPattern = RegExp(
      r'^[0-9a-fA-F]{8}-'
      r'[0-9a-fA-F]{4}-'
      r'[1-5][0-9a-fA-F]{3}-'
      r'[89abAB][0-9a-fA-F]{3}-'
      r'[0-9a-fA-F]{12}$',
    );
    return uuidPattern.hasMatch(value);
  }

  void _emitSnapshot(SyncSnapshot snapshot) {
    _snapshot = snapshot;
    if (!_snapshotController.isClosed) {
      _snapshotController.add(snapshot);
    }
  }

  void dispose() {
    _periodicTimer?.cancel();
    _syncDebounceTimer?.cancel();
    _connectivitySubscription?.cancel();
    _queueSubscription?.cancel();
    _snapshotController.close();
  }
}

class _UpdatedQueueEntry {
  final String recordId;
  final String payload;

  const _UpdatedQueueEntry({
    required this.recordId,
    required this.payload,
  });
}
