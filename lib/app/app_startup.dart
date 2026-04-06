import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/local/database_provider.dart';
import '../data/remote/supabase_config.dart';
import '../features/auth/providers/auth_provider.dart';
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

  // Restore Supabase session if user was previously signed in
  if (SupabaseConfig.isConfigured) {
    final session = SupabaseConfig.client.auth.currentSession;
    if (session != null) {
      debugPrint('[AppStartup] Restoring Supabase session for ${session.user.id}');
      ref.read(authProvider.notifier).restoreSession(session.user.id);
    }
  }

  // Start periodic sync if Supabase is configured and not demo mode
  final syncService = ref.read(syncServiceProvider);
  final authState = ref.read(authProvider);
  if (syncService != null && !authState.isDemo) {
    syncService.startPeriodicSync();
  }
});
