import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/local/database_provider.dart';
import '../../../services/backup_schedule.dart';
import '../../../services/backup_service.dart';
import '../../auth/providers/auth_provider.dart';

final backupServiceProvider = Provider<BackupService>(
  (ref) => BackupService(
    ref.watch(databaseProvider),
    ref.watch(localSessionProvider),
  ),
);

final backupScheduleProvider = Provider<BackupSchedule>(
  (ref) => BackupSchedule(
    ref.watch(backupServiceProvider),
    ref.watch(localSessionProvider),
  ),
);

final backupSchedulerProvider = Provider<void>((ref) {
  Timer? timer;
  ref.listen(authProvider, (_, auth) {
    timer?.cancel();
    if (auth.role != 'owner') return;
    final backups = ref.read(backupScheduleProvider);
    Future<void> check() async {
      try {
        await backups.runIfDue();
      } catch (_) {
        // Owner can retry or change the backup configuration in Settings.
      }
    }

    unawaited(check());
    timer = Timer.periodic(const Duration(hours: 1), (_) => unawaited(check()));
  });
  ref.onDispose(() => timer?.cancel());
});
