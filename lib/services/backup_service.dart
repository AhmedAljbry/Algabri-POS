import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../core/auth/local_session.dart';
import '../data/local/database.dart';
import 'backup_codec.dart';
import 'local_documents.dart';

class BackupService {
  BackupService(
    this._db,
    this._session, {
    Future<Directory> Function()? rootDirectory,
  }) : _rootDirectory = rootDirectory ?? getApplicationDocumentsDirectory;

  final AppDatabase _db;
  final LocalSession _session;
  final Future<Directory> Function() _rootDirectory;
  static const _tables = [
    'app_settings',
    'cashier_profiles',
    'categories',
    'customers',
    'products',
    'orders',
    'order_items',
    'sale_item_costs',
    'expenses',
    'refunds',
    'stock_movements',
    'suspended_sales',
    'audit_events',
  ];
  static const _maxImageBytes = 3 * 1024 * 1024;
  static const _maxImagesBytes = 9 * 1024 * 1024;
  static const _maxRows = 100000;
  static final _safeName = RegExp(
    r'^[A-Za-z0-9_-]+\.(?:jpg|jpeg|png|webp|heic)$',
    caseSensitive: false,
  );

  static bool _businessSetting(String key) =>
      !key.startsWith('owner_') && !key.startsWith('cashier_login_');

  Future<Uint8List> createBackup(String password) {
    _session.requireOwner();
    return _db.transaction(() => _snapshot(password));
  }

  Future<bool> export(String password) async {
    final bytes = await createBackup(password);
    _session.requireOwner();
    return LocalDocuments.save(
      'Algabri-POS-backup.algabri',
      'application/octet-stream',
      bytes,
    );
  }

  Future<File> restore(Uint8List bytes, String password) async {
    final owner = _session.requireOwner();
    final parsed =
        jsonDecode(await BackupCodec.open(bytes, password))
            as Map<String, dynamic>;
    if (parsed['schema'] != _db.schemaVersion) {
      throw const FormatException('Backup schema is unsupported.');
    }
    final tables = parsed['tables'] as Map<String, dynamic>;
    final images = parsed['images'] as Map<String, dynamic>;
    if (tables.length != _tables.length || !_tables.every(tables.containsKey)) {
      throw const FormatException('Backup table list is invalid.');
    }
    final actual = <String, List<Map<String, dynamic>>>{};
    var rowCount = 0;
    for (final name in _tables) {
      final columns = await _db
          .customSelect('PRAGMA table_info("$name")')
          .get();
      final fields = {
        for (final column in columns)
          column.read<String>('name'): (
            column.read<String>('type'),
            column.read<int>('notnull') == 1,
          ),
      };
      final rows = (tables[name] as List).cast<Map<String, dynamic>>();
      rowCount += rows.length;
      if (rowCount > _maxRows) {
        throw const FormatException('Backup row count exceeds the limit.');
      }
      for (final row in rows) {
        if (row.length != fields.length ||
            !fields.keys.every(row.containsKey) ||
            !fields.entries.every(
              (field) => _valid(field.value, row[field.key]),
            )) {
          throw const FormatException('Backup contains an invalid record.');
        }
      }
      actual[name] = rows;
    }

    _validateBusinessRows(actual);
    var imageBytes = 0;
    final decoded = <String, Uint8List>{};
    final productImages = actual['products']!;
    final references = productImages
        .map((row) => row['image_filename'])
        .whereType<String>()
        .toSet();
    for (final image in images.entries) {
      if (!_safeName.hasMatch(image.key) || !references.contains(image.key)) {
        throw const FormatException('Backup contains an invalid image name.');
      }
      final data = base64Decode(image.value as String);
      imageBytes += data.length;
      if (data.length > _maxImageBytes ||
          imageBytes > _maxImagesBytes ||
          !_validImage(data)) {
        throw const FormatException('Backup contains an invalid image.');
      }
      decoded[image.key] = data;
    }

    final store = await _directories();
    final restored = <File>[];
    final names = <String, String>{};
    try {
      for (final entry in decoded.entries) {
        final fileName = '${const Uuid().v4()}${path.extension(entry.key)}';
        final target = File(path.join(store.images.path, fileName));
        restored.add(target);
        await target.writeAsBytes(entry.value, flush: true);
        names[entry.key] = fileName;
      }
      for (final row in productImages) {
        row['image_filename'] = names[row['image_filename']];
        row['image_url'] = null;
      }
      _session.requireOwner();
      final safety = await _db.transaction(() async {
        final now = DateTime.now().millisecondsSinceEpoch;
        final encryptedSafety = await _snapshot(password);
        final safety = File(
          path.join(store.safety.path, 'before-restore-$now.algabri'),
        );
        await safety.writeAsBytes(encryptedSafety, flush: true);
        for (final name in _tables.reversed) {
          if (name == 'app_settings') {
            final existing = await _db.settingsDao.getAll();
            for (final key in existing.keys.where(_businessSetting)) {
              await _db.customStatement(
                'DELETE FROM app_settings WHERE key = ?',
                [key],
              );
            }
          } else {
            await _db.customStatement('DELETE FROM "$name"');
          }
        }
        for (final entry in actual.entries) {
          for (final row in entry.value) {
            if (entry.key == 'app_settings' &&
                !_businessSetting(row['key'] as String)) {
              continue;
            }
            final columns = row.keys.map((key) => '"$key"').join(',');
            final placeholders = List.filled(row.length, '?').join(',');
            await _db.customStatement(
              'INSERT INTO "${entry.key}" ($columns) VALUES ($placeholders)',
              row.values.toList(),
            );
          }
        }
        if ((await _db.customSelect('PRAGMA foreign_key_check').get())
            .isNotEmpty) {
          throw const FormatException('Backup contains invalid relationships.');
        }
        await _db.audit(owner.id, 'backup.restore', 'database', now);
        return safety;
      });
      _db.notifyUpdates({
        for (final table in _db.allTables) TableUpdate.onTable(table),
      });
      return safety;
    } catch (_) {
      for (final file in restored) {
        if (await file.exists()) await file.delete();
      }
      rethrow;
    }
  }

  Future<Uint8List> _snapshot(String password) async {
    final tables = <String, List<Map<String, dynamic>>>{};
    var rowCount = 0;
    for (final name in _tables) {
      final rows = await _db
          .customSelect('SELECT * FROM "$name" LIMIT ${_maxRows + 1}')
          .get();
      rowCount += rows.length;
      if (rowCount > _maxRows) {
        throw const FormatException('Backup exceeds the maximum record count.');
      }
      tables[name] = [
        for (final row in rows)
          if (name != 'app_settings' ||
              _businessSetting(row.read<String>('key')))
            row.data,
      ];
    }
    final images = <String, String>{};
    final folders = await _directories();
    var imageBytes = 0;
    for (final name
        in tables['products']!
            .map((row) => row['image_filename'])
            .whereType<String>()
            .toSet()) {
      if (!_safeName.hasMatch(name)) continue;
      final file = File(path.join(folders.images.path, name));
      if (!await file.exists()) continue;
      final length = await file.length();
      imageBytes += length;
      if (length > _maxImageBytes || imageBytes > _maxImagesBytes) {
        throw const FormatException(
          'Product images exceed the local backup limit.',
        );
      }
      images[name] = base64Encode(await file.readAsBytes());
    }
    return BackupCodec.seal(
      jsonEncode({
        'schema': _db.schemaVersion,
        'tables': tables,
        'images': images,
      }),
      password,
    );
  }

  Future<({Directory images, Directory safety})> _directories() async {
    final base = await _rootDirectory();
    final images = await Directory(
      path.join(base.path, 'product_images'),
    ).create(recursive: true);
    final safety = await Directory(
      path.join(base.path, 'restore_safety'),
    ).create(recursive: true);
    return (images: images, safety: safety);
  }

  static void _validateBusinessRows(
    Map<String, List<Map<String, dynamic>>> tables,
  ) {
    bool amount(Object? value) =>
        value is int && value >= 0 && value <= 99999999999999999;
    final orderIds = tables['orders']!.map((row) => row['id']).toSet();
    for (final line in tables['order_items']!) {
      if (!orderIds.contains(line['order_id']) ||
          !amount(line['quantity']) ||
          line['quantity'] == 0) {
        throw const FormatException('Backup contains an invalid invoice line.');
      }
    }
    for (final product in tables['products']!) {
      if (!amount(product['stock_qty']) ||
          (product['stock_qty'] as int) > 1000000 ||
          !amount(product['minimum_stock']) ||
          !amount(product['cost_minor'])) {
        throw const FormatException(
          'Backup contains an invalid product balance.',
        );
      }
    }
    for (final sale in tables['orders']!) {
      if (sale['issuer'] == null) continue;
      final issuer =
          jsonDecode(sale['issuer'] as String) as Map<String, dynamic>;
      if (!amount(sale['subtotal_minor']) ||
          !amount(sale['tax_minor']) ||
          !amount(sale['total_minor']) ||
          sale['total_minor'] !=
              (sale['subtotal_minor'] as int) + (sale['tax_minor'] as int) ||
          issuer['name'] is! String ||
          issuer['currency'] is! String) {
        throw const FormatException('Backup contains invalid invoice totals.');
      }
    }
  }

  static bool _valid((String, bool) field, Object? value) {
    if (value == null) return !field.$2;
    return switch (field.$1) {
      'TEXT' => value is String && value.length <= 65536,
      'INTEGER' => value is int,
      'REAL' => value is num && value.isFinite,
      _ => false,
    };
  }

  static bool _validImage(Uint8List data) =>
      data.length > 12 &&
      ((data[0] == 0xff && data[1] == 0xd8 && data[2] == 0xff) ||
          (data[0] == 0x89 &&
              data[1] == 0x50 &&
              data[2] == 0x4e &&
              data[3] == 0x47) ||
          (String.fromCharCodes(data.sublist(0, 4)) == 'RIFF' &&
              String.fromCharCodes(data.sublist(8, 12)) == 'WEBP') ||
          String.fromCharCodes(data.sublist(4, 8)) == 'ftyp');
}
