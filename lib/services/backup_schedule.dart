import 'dart:io';

import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

import '../core/auth/local_credentials.dart';
import '../core/auth/local_session.dart';
import 'backup_service.dart';
import 'local_documents.dart';

class BackupSchedule {
  BackupSchedule(this._backup, this._session);
  final BackupService _backup;
  final LocalSession _session;
  static const _channel = MethodChannel('com.algabri.pos/backup-credential');
  static const _dailyPrefix = 'scheduled-';
  bool _running = false;

  Future<bool> get enabled async {
    _session.requireOwner();
    return await _channel.invokeMethod<bool>('enabled') ?? false;
  }

  Future<void> enable(String password) {
    _session.requireOwner();
    LocalCredentials.validatePassword(password);
    return _channel.invokeMethod<void>('set', password);
  }

  Future<void> disable() {
    _session.requireOwner();
    return _channel.invokeMethod<void>('clear');
  }

  Future<void> runIfDue() async {
    _session.requireOwner();
    if (_running) return;
    _running = true;
    try {
      final password = await _channel.invokeMethod<String>('read');
      if (password == null) return;
      final dir = await _archiveDirectory();
      final day = DateFormat('yyyy-MM-dd', 'en').format(DateTime.now());
      final file = File(path.join(dir.path, '$_dailyPrefix$day.algabri'));
      if (await file.exists()) return;
      final bytes = await _backup.createBackup(password);
      final staged = File('${file.path}.tmp');
      await staged.writeAsBytes(bytes, flush: true);
      await staged.rename(file.path);
      final older = await _list(_dailyPrefix);
      for (final old in older.skip(3)) {
        await old.delete();
      }
    } finally {
      _running = false;
    }
  }

  Future<bool> exportLatest({required bool scheduled}) async {
    _session.requireOwner();
    final copies = await _list(scheduled ? _dailyPrefix : 'before-restore-');
    if (copies.isEmpty) return false;
    return LocalDocuments.save(
      path.basename(copies.first.path),
      'application/octet-stream',
      await copies.first.readAsBytes(),
    );
  }

  Future<List<File>> _list(String prefix) async {
    final dir = await _archiveDirectory();
    final files = await dir
        .list(followLinks: false)
        .where((item) {
          final name = path.basename(item.path);
          return item is File &&
              name.startsWith(prefix) &&
              name.endsWith('.algabri');
        })
        .cast<File>()
        .toList();
    return files..sort((a, b) => b.path.compareTo(a.path));
  }

  Future<Directory> _archiveDirectory() async {
    final base = await getApplicationDocumentsDirectory();
    return Directory(
      path.join(base.path, 'restore_safety'),
    ).create(recursive: true);
  }
}
