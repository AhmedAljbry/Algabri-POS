import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/local/database_provider.dart';

final appStartupProvider = FutureProvider<void>((ref) async {
  await ref.watch(databaseProvider).customSelect('SELECT 1').getSingle();
});
