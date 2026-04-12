import 'package:drift/drift.dart';

import '../database.dart';
import '../tables/sync_queue_table.dart';

part 'sync_dao.g.dart';

@DriftAccessor(tables: [SyncQueue])
class SyncDao extends DatabaseAccessor<AppDatabase> with _$SyncDaoMixin {
  SyncDao(super.db);

  Future<void> addToQueue(SyncQueueCompanion entry) {
    return into(syncQueue).insert(entry);
  }

  Future<List<SyncQueueEntry>> getPendingEntries() {
    return (select(syncQueue)
          ..where((s) => s.attempts.isSmallerThanValue(5))
          ..orderBy([
            (s) => OrderingTerm.asc(s.priority),
            (s) => OrderingTerm.asc(s.createdAt),
          ]))
        .get();
  }

  Future<List<SyncQueueEntry>> getAllEntries() {
    return (select(syncQueue)
          ..orderBy([
            (s) => OrderingTerm.asc(s.priority),
            (s) => OrderingTerm.asc(s.createdAt),
          ]))
        .get();
  }

  Future<void> markAttempt(int id, String? error) async {
    final entry = await (select(syncQueue)..where((s) => s.id.equals(id)))
        .getSingleOrNull();
    if (entry == null) return;

    await (update(syncQueue)..where((s) => s.id.equals(id))).write(
      SyncQueueCompanion(
        attempts: Value(entry.attempts + 1),
        lastError: Value(error),
      ),
    );
  }

  Future<void> removeEntry(int id) {
    return (delete(syncQueue)..where((s) => s.id.equals(id))).go();
  }

  Future<List<SyncQueueEntry>> getFailedEntries() {
    return (select(syncQueue)
          ..where((s) => s.attempts.isBiggerOrEqualValue(5))
          ..orderBy([
            (s) => OrderingTerm.asc(s.priority),
            (s) => OrderingTerm.asc(s.createdAt),
          ]))
        .get();
  }

  Future<void> resetFailedEntries() {
    return (update(syncQueue)..where((s) => s.attempts.isBiggerOrEqualValue(5)))
        .write(
      const SyncQueueCompanion(
        attempts: Value(0),
        lastError: Value(null),
      ),
    );
  }

  Future<int> getPendingCount() {
    return (select(syncQueue)
          ..where((s) => s.attempts.isSmallerThanValue(5)))
        .get()
        .then((rows) => rows.length);
  }

  Stream<List<SyncQueueEntry>> watchAllEntries() {
    return (select(syncQueue)
          ..orderBy([
            (s) => OrderingTerm.asc(s.priority),
            (s) => OrderingTerm.asc(s.createdAt),
          ]))
        .watch();
  }

  Stream<int> watchPendingCount() {
    return (select(syncQueue)
          ..where((s) => s.attempts.isSmallerThanValue(5)))
        .watch()
        .map((rows) => rows.length);
  }

  Future<bool> hasQueuedRecord(String table, String recordId) async {
    final entries = await (select(syncQueue)
          ..where((s) =>
              s.targetTable.equals(table) & s.recordId.equals(recordId))
          ..limit(1))
        .get();
    return entries.isNotEmpty;
  }

  Future<void> updateEntry(
    int id, {
    String? recordId,
    String? payload,
    int? attempts,
    String? lastError,
  }) {
    return (update(syncQueue)..where((s) => s.id.equals(id))).write(
      SyncQueueCompanion(
        recordId: recordId == null ? const Value.absent() : Value(recordId),
        payload: payload == null ? const Value.absent() : Value(payload),
        attempts: attempts == null ? const Value.absent() : Value(attempts),
        lastError: lastError == null ? const Value.absent() : Value(lastError),
      ),
    );
  }

  /// Removes all pending (not yet failed) entries for a given table + recordId.
  /// Used to deduplicate before re-enqueueing an updated record.
  Future<void> removePendingForRecord(String table, String recordId) {
    return (delete(syncQueue)
          ..where((s) =>
              s.targetTable.equals(table) &
              s.recordId.equals(recordId) &
              s.attempts.isSmallerThanValue(5)))
        .go();
  }
}
