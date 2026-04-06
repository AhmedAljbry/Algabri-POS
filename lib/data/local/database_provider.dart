import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../services/sync_service.dart';
import '../remote/order_remote.dart';
import '../remote/product_remote.dart';
import '../remote/supabase_config.dart';
import '../repositories/auth_repository.dart';
import '../repositories/order_repository.dart';
import '../repositories/product_repository.dart';
import '../repositories/settings_repository.dart';
import '../repositories/sync_repository.dart';
import 'database.dart';
import 'daos/sync_dao.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(() => db.close());
  return db;
});

final productRepositoryProvider = Provider<ProductRepository>((ref) {
  return ProductRepository(ref.watch(databaseProvider));
});

final orderRepositoryProvider = Provider<OrderRepository>((ref) {
  return OrderRepository(
    ref.watch(databaseProvider),
    ref.watch(productRepositoryProvider),
  );
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(ref.watch(databaseProvider));
});

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  return SettingsRepository(ref.watch(databaseProvider));
});

// ── Sync layer providers ──

final syncDaoProvider = Provider<SyncDao>((ref) {
  return ref.watch(databaseProvider).syncDao;
});

final productRemoteProvider = Provider<ProductRemote?>((ref) {
  if (!SupabaseConfig.isConfigured) return null;
  return ProductRemote(SupabaseConfig.client);
});

final orderRemoteProvider = Provider<OrderRemote?>((ref) {
  if (!SupabaseConfig.isConfigured) return null;
  return OrderRemote(SupabaseConfig.client);
});

final syncServiceProvider = Provider<SyncService?>((ref) {
  final productRemote = ref.watch(productRemoteProvider);
  final orderRemote = ref.watch(orderRemoteProvider);
  if (productRemote == null || orderRemote == null) return null;

  final service = SyncService(
    syncDao: ref.watch(syncDaoProvider),
    productRemote: productRemote,
    orderRemote: orderRemote,
  );
  ref.onDispose(() => service.dispose());
  return service;
});

final syncStatusProvider = StreamProvider<SyncStatus>((ref) {
  final service = ref.watch(syncServiceProvider);
  if (service == null) {
    return Stream.value(SyncStatus.synced);
  }
  return service.statusStream;
});

final pendingCountProvider = StreamProvider<int>((ref) {
  final syncDao = ref.watch(syncDaoProvider);
  return syncDao.watchPendingCount();
});

final syncRepositoryProvider = Provider<SyncRepository?>((ref) {
  final productRemote = ref.watch(productRemoteProvider);
  if (productRemote == null) return null;
  return SyncRepository(
    db: ref.watch(databaseProvider),
    productRemote: productRemote,
  );
});
