import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/local_session.dart';
import '../../services/demo_data_service.dart';
import '../../services/product_image_service.dart';
import '../repositories/auth_repository.dart';
import '../repositories/business_repository.dart';
import '../repositories/order_repository.dart';
import '../repositories/product_repository.dart';
import '../repositories/settings_repository.dart';
import 'database.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final localSessionProvider = Provider<LocalSession>((ref) => LocalSession());

final productRepositoryProvider = Provider<ProductRepository>((ref) {
  return ProductRepository(
    ref.watch(databaseProvider),
    ref.watch(localSessionProvider),
  );
});

final orderRepositoryProvider = Provider<OrderRepository>((ref) {
  return OrderRepository(
    ref.watch(databaseProvider),
    ref.watch(localSessionProvider),
  );
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(
    ref.watch(databaseProvider),
    ref.watch(localSessionProvider),
  );
});

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  return SettingsRepository(
    ref.watch(databaseProvider),
    ref.watch(localSessionProvider),
  );
});

final saleSettingsProvider = FutureProvider<SaleSettings>(
  (ref) => ref.watch(settingsRepositoryProvider).saleSettings(),
);

final businessRepositoryProvider = Provider<BusinessRepository>(
  (ref) => BusinessRepository(
    ref.watch(databaseProvider),
    ref.watch(localSessionProvider),
  ),
);

final categoriesProvider = FutureProvider.autoDispose<List<String>>(
  (ref) => ref.watch(businessRepositoryProvider).categories(),
);

final demoDataServiceProvider = Provider<DemoDataService>(
  (ref) => DemoDataService(
    ref.watch(databaseProvider),
    ref.watch(localSessionProvider),
    ref.watch(settingsRepositoryProvider),
    ref.watch(productImageServiceProvider),
  ),
);

final demoActiveProvider = FutureProvider<bool>(
  (ref) => ref.watch(demoDataServiceProvider).isDemoActive(),
);
