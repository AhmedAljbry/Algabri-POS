import 'package:drift/drift.dart';

import '../database.dart';
import '../tables/app_settings_table.dart';

part 'settings_dao.g.dart';

@DriftAccessor(tables: [AppSettingsTable])
class SettingsDao extends DatabaseAccessor<AppDatabase>
    with _$SettingsDaoMixin {
  SettingsDao(super.db);

  Future<String?> getValue(String key) async {
    final row = await (select(appSettingsTable)
          ..where((s) => s.key.equals(key)))
        .getSingleOrNull();
    return row?.value;
  }

  Future<void> setValue(String key, String value) {
    return into(appSettingsTable).insertOnConflictUpdate(
      AppSettingsTableCompanion.insert(key: key, value: value),
    );
  }

  Future<int> getNextInvoiceNumber() async {
    final current = await getValue('invoice_counter');
    final next = (int.tryParse(current ?? '0') ?? 0) + 1;
    await setValue('invoice_counter', next.toString());
    return next;
  }

  Future<Map<String, String>> getAll() async {
    final rows = await select(appSettingsTable).get();
    return {for (final row in rows) row.key: row.value};
  }
}
