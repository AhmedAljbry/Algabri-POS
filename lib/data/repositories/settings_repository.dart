import '../../core/auth/local_session.dart';
import '../local/database.dart';

class SettingsRepository {
  SettingsRepository(this._db, this._session);

  final AppDatabase _db;
  final LocalSession _session;

  Future<String> getStoreName() async =>
      await _db.settingsDao.getValue('store_name') ?? 'Algabri POS';

  Future<String> getVatNumber() async =>
      await _db.settingsDao.getValue('vat_number') ?? '';

  Future<String> getStoreAddress() async =>
      await _db.settingsDao.getValue('store_address') ?? '';

  Future<SaleSettings> saleSettings() async => SaleSettings(
    await _db.settingsDao.getValue('currency') ?? 'SAR',
    int.tryParse(await _db.settingsDao.getValue('tax_bps') ?? '0') ?? 0,
    await _db.settingsDao.getValue('tax_included') == 'true',
    await _db.settingsDao.getValue('receipt_width') == '80' ? 80 : 58,
    await _db.settingsDao.getValue('receipt_language') ?? 'en',
  );

  Future<void> updateBusiness(String name, String address, String vat) async {
    final owner = _session.requireOwner();
    if (name.trim().isEmpty ||
        name.length > 120 ||
        address.length > 300 ||
        (vat.isNotEmpty && !RegExp(r'^3[0-9]{13}3$').hasMatch(vat))) {
      throw const FormatException(
        'Check the business name, address and VAT number.',
      );
    }
    await _db.transaction(() async {
      final previousVat = await getVatNumber();
      await _db.settingsDao.setValue('store_name', name.trim());
      await _db.settingsDao.setValue('store_address', address.trim());
      await _db.settingsDao.setValue('vat_number', vat);
      if (vat.isEmpty || previousVat.isEmpty) {
        await _db.settingsDao.setValue('tax_bps', vat.isEmpty ? '0' : '1500');
      }
      await _db.audit(
        owner.id,
        'settings.business',
        'workspace',
        DateTime.now().millisecondsSinceEpoch,
      );
    });
  }

  Future<void> configureSales(SaleSettings settings) async {
    _session.requireOwner();
    if (!RegExp(r'^[A-Z]{3}$').hasMatch(settings.currency) ||
        settings.taxBasisPoints < 0 ||
        settings.taxBasisPoints > 10000 ||
        (settings.taxBasisPoints != 0 && (await getVatNumber()).isEmpty) ||
        !{58, 80}.contains(settings.receiptWidth) ||
        !{'ar', 'en'}.contains(settings.receiptLanguage)) {
      throw const FormatException(
        'Check the currency, VAT registration and receipt options.',
      );
    }
    await _db.transaction(() async {
      await _save('currency', settings.currency);
      await _save('tax_bps', '${settings.taxBasisPoints}');
      await _save('tax_included', '${settings.taxIncluded}');
      await _save('receipt_width', '${settings.receiptWidth}');
      await _save('receipt_language', settings.receiptLanguage);
    });
  }

  Future<void> _save(String key, String value) async {
    final owner = _session.requireOwner();
    await _db.transaction(() async {
      await _db.settingsDao.setValue(key, value);
      await _db.audit(
        owner.id,
        'settings.update',
        key,
        DateTime.now().millisecondsSinceEpoch,
      );
    });
  }
}

class SaleSettings {
  const SaleSettings(
    this.currency,
    this.taxBasisPoints,
    this.taxIncluded, [
    this.receiptWidth = 58,
    this.receiptLanguage = 'en',
  ]);

  final String currency;
  final int taxBasisPoints;
  final bool taxIncluded;
  final int receiptWidth;
  final String receiptLanguage;
}
