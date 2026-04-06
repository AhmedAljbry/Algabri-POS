import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../data/local/database.dart';
import '../data/local/daos/sync_dao.dart';
import '../data/remote/order_remote.dart';
import '../data/remote/product_remote.dart';

enum SyncStatus { synced, syncing, pending, offline, error }

class SyncService {
  final SyncDao _syncDao;
  final ProductRemote _productRemote;
  final OrderRemote _orderRemote;

  bool _isSyncing = false;
  bool _isDemo = false;
  Timer? _periodicTimer;

  final _statusController = StreamController<SyncStatus>.broadcast();
  Stream<SyncStatus> get statusStream => _statusController.stream;

  SyncService({
    required SyncDao syncDao,
    required ProductRemote productRemote,
    required OrderRemote orderRemote,
  })  : _syncDao = syncDao,
        _productRemote = productRemote,
        _orderRemote = orderRemote;

  /// Start the periodic 60-second sync timer.
  void startPeriodicSync() {
    _periodicTimer?.cancel();
    // Emit initial status based on current pending count
    _syncDao.getPendingCount().then((count) {
      _statusController.add(
        count == 0 ? SyncStatus.synced : SyncStatus.pending,
      );
    });
    _periodicTimer = Timer.periodic(
      const Duration(seconds: 60),
      (_) => syncAll(),
    );
  }

  /// Stop the periodic sync timer.
  void stopPeriodicSync() {
    _periodicTimer?.cancel();
    _periodicTimer = null;
  }

  /// Set demo mode flag. When true, sync is disabled.
  void setDemoMode(bool isDemo) {
    _isDemo = isDemo;
    if (isDemo) {
      stopPeriodicSync();
      _statusController.add(SyncStatus.synced);
    }
  }

  /// Called when connectivity changes. Triggers sync if coming back online.
  void onConnectivityChanged(bool isOnline) {
    if (_isDemo) return;
    if (isOnline) {
      syncAll();
    } else {
      _statusController.add(SyncStatus.offline);
    }
  }

  /// Process all pending sync queue entries.
  Future<void> syncAll() async {
    if (_isSyncing || _isDemo) return;
    _isSyncing = true;
    _statusController.add(SyncStatus.syncing);

    try {
      final entries = await _syncDao.getPendingEntries();
      if (entries.isEmpty) {
        _statusController.add(SyncStatus.synced);
        return;
      }

      // Track which order_items have been processed as part of an order batch
      final processedIds = <int>{};

      for (final entry in entries) {
        if (processedIds.contains(entry.id)) continue;

        try {
          if (entry.targetTable == 'orders') {
            // Batch: find matching order_items in the pending list
            final orderPayload =
                jsonDecode(entry.payload) as Map<String, dynamic>;
            final orderId = orderPayload['id'] as String;

            final itemEntries = entries.where(
              (e) =>
                  e.targetTable == 'order_items' &&
                  !processedIds.contains(e.id) &&
                  _getOrderIdFromPayload(e.payload) == orderId,
            );

            final itemPayloads = itemEntries
                .map((e) =>
                    jsonDecode(e.payload) as Map<String, dynamic>)
                .toList();

            await _orderRemote.insertOrderWithItems(
              orderPayload,
              itemPayloads,
            );

            // Remove all successfully synced entries
            await _syncDao.removeEntry(entry.id);
            for (final itemEntry in itemEntries) {
              processedIds.add(itemEntry.id);
              await _syncDao.removeEntry(itemEntry.id);
            }
          } else if (entry.targetTable == 'order_items') {
            // Skip — handled as part of order batch above
            continue;
          } else if (entry.targetTable == 'products') {
            await _processProductEntry(entry);
            await _syncDao.removeEntry(entry.id);
          }
        } catch (e) {
          debugPrint('[SyncService] Error processing entry ${entry.id}: $e');
          await _syncDao.markAttempt(entry.id, e.toString());
        }
      }

      final remaining = await _syncDao.getPendingCount();
      _statusController.add(
        remaining == 0 ? SyncStatus.synced : SyncStatus.pending,
      );
    } catch (e) {
      debugPrint('[SyncService] syncAll error: $e');
      _statusController.add(SyncStatus.error);
    } finally {
      _isSyncing = false;
    }
  }

  Future<void> _processProductEntry(SyncQueueEntry entry) async {
    final payload = jsonDecode(entry.payload) as Map<String, dynamic>;

    switch (entry.action) {
      case 'INSERT':
      case 'UPDATE':
        final now = DateTime.now().millisecondsSinceEpoch;
        final upsertPayload = {
          ...payload,
          'is_deleted': false,
          'created_at': payload['created_at'] ?? now,
          'updated_at': now,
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

  String? _getOrderIdFromPayload(String payloadJson) {
    try {
      final payload = jsonDecode(payloadJson) as Map<String, dynamic>;
      return payload['order_id'] as String?;
    } catch (_) {
      return null;
    }
  }

  void dispose() {
    _periodicTimer?.cancel();
    _statusController.close();
  }
}
