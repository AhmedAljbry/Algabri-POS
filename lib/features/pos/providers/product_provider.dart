import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/product_model.dart';
import '../../../data/local/database_provider.dart';

final productsProvider = StreamProvider<List<Product>>((ref) {
  final repo = ref.watch(productRepositoryProvider);
  return repo.watchAll();
});

final productByIdProvider =
    FutureProvider.family<Product?, String>((ref, id) {
  final repo = ref.watch(productRepositoryProvider);
  return repo.getById(id);
});
