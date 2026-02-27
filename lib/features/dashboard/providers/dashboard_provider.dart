import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/local/database_provider.dart';
import '../../../data/repositories/order_repository.dart';

final dashboardMetricsProvider =
    FutureProvider.autoDispose<DashboardMetrics>((ref) {
  final repo = ref.watch(orderRepositoryProvider);
  return repo.getDashboardMetrics();
});
