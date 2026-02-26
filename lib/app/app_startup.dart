import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/local/database_provider.dart';
import '../services/demo_service.dart';

final demoServiceProvider = Provider<DemoService>((ref) {
  return DemoService(ref.watch(databaseProvider));
});

final appStartupProvider = FutureProvider<void>((ref) async {
  final demoService = ref.read(demoServiceProvider);
  final isEmpty = await demoService.isDatabaseEmpty();
  if (isEmpty) {
    await demoService.seedAll();
  }
});
