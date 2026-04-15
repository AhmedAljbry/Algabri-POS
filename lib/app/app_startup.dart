import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/local/database_provider.dart';
import '../data/remote/supabase_config.dart';
import '../features/auth/providers/auth_provider.dart';

final appStartupProvider = FutureProvider<void>((ref) async {
  final db = ref.read(databaseProvider);
  final settingsDao = db.settingsDao;

  // First-run: seed default settings if not yet present
  final storeName = await settingsDao.getValue('store_name');
  if (storeName == null) {
    await settingsDao.setValue('store_name', 'Nexus POS');
    await settingsDao.setValue('vat_number', '');
    await settingsDao.setValue('invoice_counter', '0');
  }

  // Restore Supabase session if user was previously signed in
  if (SupabaseConfig.isConfigured) {
    final session = SupabaseConfig.client.auth.currentSession;
    if (session != null) {
      debugPrint('[AppStartup] Restoring Supabase session for ${session.user.id}');
      ref.read(authProvider.notifier).restoreSession(session.user.id);
    }
  }

  final syncService = ref.read(syncServiceProvider);
  if (syncService != null) {
    await syncService.start();
  }
});
