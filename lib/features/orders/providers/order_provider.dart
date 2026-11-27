import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/order_model.dart';
import '../../../data/local/database_provider.dart';

final ordersProvider = StreamProvider.autoDispose<List<Order>>((ref) {
  final repo = ref.watch(orderRepositoryProvider);
  return repo.watchAll();
});

final orderByIdProvider = FutureProvider.autoDispose.family<Order?, String>((
  ref,
  id,
) {
  final repo = ref.watch(orderRepositoryProvider);
  return repo.getById(id);
});
