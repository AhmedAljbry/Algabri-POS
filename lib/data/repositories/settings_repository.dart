import '../local/database.dart';
import '../local/daos/settings_dao.dart';

class SettingsRepository {
  final SettingsDao _settingsDao;

  SettingsRepository(AppDatabase db) : _settingsDao = db.settingsDao;

  Future<String?> getSetting(String key) {
    return _settingsDao.getValue(key);
  }

  Future<void> setSetting(String key, String value) {
    return _settingsDao.setValue(key, value);
  }

  Future<Map<String, String>> getAllSettings() {
    return _settingsDao.getAll();
  }

  // Typed getters for known keys

  Future<String> getStoreName() async {
    return await _settingsDao.getValue('store_name') ?? 'Nexus POS';
  }

  Future<void> setStoreName(String name) {
    return _settingsDao.setValue('store_name', name);
  }

  Future<String> getVatNumber() async {
    return await _settingsDao.getValue('vat_number') ?? '';
  }

  Future<void> setVatNumber(String vatNumber) {
    return _settingsDao.setValue('vat_number', vatNumber);
  }

  Future<String> getStoreAddress() async {
    return await _settingsDao.getValue('store_address') ?? '';
  }

  Future<void> setStoreAddress(String address) {
    return _settingsDao.setValue('store_address', address);
  }

  Future<bool> isDemoMode() async {
    final value = await _settingsDao.getValue('is_demo_mode');
    return value == 'true';
  }

  Future<void> setDemoMode(bool enabled) {
    return _settingsDao.setValue('is_demo_mode', enabled.toString());
  }
}
