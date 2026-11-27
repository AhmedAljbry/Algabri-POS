import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/product_model.dart';
import '../../../data/local/database_provider.dart';

final productsProvider = StreamProvider.autoDispose<List<Product>>((ref) {
  final repo = ref.watch(productRepositoryProvider);
  return repo.watchAll();
});
