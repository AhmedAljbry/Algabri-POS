import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../services/sync_service.dart';
import '../remote/cashier_remote.dart';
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
  return AuthRepository(
    ref.watch(databaseProvider),
    ref.watch(syncDaoProvider),
  );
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

final cashierRemoteProvider = Provider<CashierRemote?>((ref) {
  if (!SupabaseConfig.isConfigured) return null;
  return CashierRemote(SupabaseConfig.client);
});

final syncRepositoryProvider = Provider<SyncRepository?>((ref) {
  final productRemote = ref.watch(productRemoteProvider);
  final cashierRemote = ref.watch(cashierRemoteProvider);
  final orderRemote = ref.watch(orderRemoteProvider);
  if (productRemote == null || cashierRemote == null || orderRemote == null) {
    return null;
  }
  return SyncRepository(
    db: ref.watch(databaseProvider),
    productRemote: productRemote,
    cashierRemote: cashierRemote,
    orderRemote: orderRemote,
  );
});

final syncServiceProvider = Provider<SyncService?>((ref) {
  final db = ref.watch(databaseProvider);
  final productRemote = ref.watch(productRemoteProvider);
  final orderRemote = ref.watch(orderRemoteProvider);
  final cashierRemote = ref.watch(cashierRemoteProvider);
  final syncRepository = ref.watch(syncRepositoryProvider);
  if (productRemote == null ||
      orderRemote == null ||
      cashierRemote == null ||
      syncRepository == null) {
    return null;
  }

  final service = SyncService(
    db: db,
    syncDao: ref.watch(syncDaoProvider),
    productRemote: productRemote,
    orderRemote: orderRemote,
    cashierRemote: cashierRemote,
    syncRepository: syncRepository,
  );
  ref.onDispose(() => service.dispose());
  return service;
});

final syncSnapshotProvider = StreamProvider<SyncSnapshot>((ref) async* {
  final service = ref.watch(syncServiceProvider);
  if (service == null) {
    yield const SyncSnapshot(hasCloudSession: false);
    return;
  }
  yield service.currentSnapshot;
  yield* service.snapshotStream;
});
