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

  Future<int> getPendingCount() {
    return (select(syncQueue)
          ..where((s) => s.attempts.isSmallerThanValue(5)))
        .get()
        .then((rows) => rows.length);
  }

  Stream<int> watchPendingCount() {
    return (select(syncQueue)
          ..where((s) => s.attempts.isSmallerThanValue(5)))
        .watch()
        .map((rows) => rows.length);
  }
}
