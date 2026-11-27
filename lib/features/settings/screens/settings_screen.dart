import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/appearance.dart';
import '../../../data/local/database.dart';
import '../../../data/local/database_provider.dart';
import '../../../data/repositories/settings_repository.dart';
import '../../../shared/widgets/demo_banner.dart';
import '../../../shared/widgets/field_dialog.dart';
import '../../auth/providers/auth_provider.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsState();
}

class _SettingsState extends ConsumerState<SettingsScreen> {
  bool _working = false;

  void _message(String message) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(message)));

  Future<void> _perform(Future<void> Function() action) async {
    setState(() => _working = true);
    try {
      await action();
      if (mounted) {
        ref.invalidate(saleSettingsProvider);
        _message(context.tr('Saved.', 'تم الحفظ.'));
      }
    } catch (error) {
      if (mounted) _message(error.toString());
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _credentials(bool owner) async {
    final tr = context.tr;
    final values = await requestFields(
      context,
      owner
          ? tr('Change password', 'تغيير كلمة المرور')
          : tr('Change PIN', 'تغيير الرقم السري'),
      [
        field(tr('Current credential', 'الرمز الحالي'), secret: true),
        field(tr('New credential', 'الرمز الجديد'), secret: true),
        field(tr('Confirm new credential', 'تأكيد الرمز الجديد'), secret: true),
      ],
    );
    if (!mounted || values == null) return;
    if (values[1] != values[2]) {
      _message(tr('Credentials do not match.', 'الرمزان غير متطابقين.'));
      return;
    }
    final auth = ref.read(authRepositoryProvider);
    final name = ref.read(authProvider).currentCashierName ?? '';
    await _perform(
      () => owner
          ? auth.changeOwnerPassword(values[0], values[1])
          : auth.changePinForCashier(name, values[0], values[1]),
    );
  }

  Future<void> _business() async {
    final tr = context.tr;
    final repo = ref.read(settingsRepositoryProvider);
    final name = await repo.getStoreName();
    final address = await repo.getStoreAddress();
    final vat = await repo.getVatNumber();
    if (!mounted) return;
    final values = await requestFields(
      context,
      tr('Business details', 'بيانات النشاط'),
      [
        field(tr('Name', 'الاسم'), value: name),
        field(tr('Address', 'العنوان'), value: address),
        field(
          tr('Saudi VAT number, if applicable', 'الرقم الضريبي السعودي إن وجد'),
          value: vat,
        ),
      ],
    );
    if (!mounted || values == null) return;
    await _perform(
      () => repo.updateBusiness(values[0], values[1], values[2].trim()),
    );
  }

  Future<void> _sales() async {
    final tr = context.tr;
    final repo = ref.read(settingsRepositoryProvider);
    final existing = await repo.saleSettings();
    if (!mounted) return;
    var currency = existing.currency;
    var rate = (existing.taxBasisPoints / 100).toStringAsFixed(2);
    var included = existing.taxIncluded;
    var width = existing.receiptWidth;
    var language = existing.receiptLanguage;
    final result = await showDialog<SaleSettings>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: Text(
            tr('Tax, currency and receipts', 'الضريبة والعملة والإيصالات'),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: currency,
                  decoration: InputDecoration(
                    labelText: tr('Currency', 'العملة'),
                  ),
                  items: [
                    for (final value in {currency, 'SAR', 'AED', 'USD', 'EUR'})
                      DropdownMenuItem(value: value, child: Text(value)),
                  ],
                  onChanged: (value) => update(() => currency = value!),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  initialValue: rate,
                  onChanged: (value) => update(() => rate = value),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: tr('VAT rate (%)', 'نسبة الضريبة (%)'),
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(tr('Prices include VAT', 'الأسعار تشمل الضريبة')),
                  value: included,
                  onChanged: (value) => update(() => included = value),
                ),
                DropdownButtonFormField<int>(
                  initialValue: width,
                  decoration: InputDecoration(
                    labelText: tr('Receipt width', 'عرض الإيصال'),
                  ),
                  items: [
                    for (final value in [58, 80])
                      DropdownMenuItem(value: value, child: Text('$value mm')),
                  ],
                  onChanged: (value) => update(() => width = value!),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: language,
                  decoration: InputDecoration(
                    labelText: tr('Receipt language', 'لغة الإيصال'),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'en', child: Text('English')),
                    DropdownMenuItem(value: 'ar', child: Text('العربية')),
                  ],
                  onChanged: (value) => update(() => language = value!),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(tr('Cancel', 'إلغاء')),
            ),
            FilledButton(
              onPressed: () {
                final parsed = double.tryParse(rate.replaceAll(',', '.'));
                if (parsed == null ||
                    !parsed.isFinite ||
                    parsed < 0 ||
                    parsed > 100) {
                  return;
                }
                Navigator.pop(
                  context,
                  SaleSettings(
                    currency,
                    (parsed * 100).round(),
                    included,
                    width,
                    language,
                  ),
                );
              },
              child: Text(tr('Save', 'حفظ')),
            ),
          ],
        ),
      ),
    );
    if (mounted && result != null) {
      await _perform(() => repo.configureSales(result));
    }
  }

  Future<void> _cashier(String action, [CashierProfileRow? cashier]) async {
    final tr = context.tr;
    final repo = ref.read(authRepositoryProvider);
    if (action == 'activate') {
      await _perform(
        () => cashier!.isActive
            ? repo.deactivateCashier(cashier.id)
            : repo.reactivateCashier(cashier.id),
      );
      return;
    }
    final values = await requestFields(
      context,
      cashier == null ? tr('Add cashier', 'إضافة موظف صندوق') : cashier.name,
      [
        if (action != 'pin')
          field(tr('Name', 'الاسم'), value: cashier?.name ?? ''),
        if (action != 'rename')
          field(
            tr('Six-digit PIN', 'رقم سري من ست خانات'),
            secret: true,
            keyboard: TextInputType.number,
          ),
      ],
    );
    if (values == null || !mounted) return;
    await _perform(
      () => switch (action) {
        'pin' => repo.resetCashierPin(cashier!.id, values.single),
        'rename' => repo.updateCashierName(cashier!.id, values.single),
        _ => repo.createCashier(values[0], values[1]),
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final auth = ref.watch(authProvider);
    final owner = auth.role == 'owner';
    return Scaffold(
      appBar: AppBar(title: Text(tr('Settings', 'الإعدادات'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_working) const LinearProgressIndicator(),
          ListTile(
            leading: const Icon(Icons.account_circle_outlined),
            title: Text(auth.currentCashierName ?? ''),
            trailing: IconButton(
              tooltip: tr('Sign out', 'تسجيل الخروج'),
              icon: const Icon(Icons.logout),
              onPressed: _working
                  ? null
                  : () => ref.read(authProvider.notifier).logout(),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.lock_outline),
            title: Text(
              owner
                  ? tr('Change password', 'تغيير كلمة المرور')
                  : tr('Change PIN', 'تغيير الرقم السري'),
            ),
            onTap: _working ? null : () => _credentials(owner),
          ),
          if (owner) ...[
            ListTile(
              leading: const Icon(Icons.storefront_outlined),
              title: Text(tr('Business details', 'بيانات النشاط')),
              onTap: _working ? null : _business,
            ),
            ListTile(
              leading: const Icon(Icons.receipt_long_outlined),
              title: Text(
                tr('Tax, currency and receipts', 'الضريبة والعملة والإيصالات'),
              ),
              onTap: _working ? null : _sales,
            ),
            ListTile(
              leading: const Icon(Icons.save_alt),
              title: Text(
                tr('Backup and restore', 'النسخ الاحتياطي والاستعادة'),
              ),
              onTap: () => context.push('/business/backup'),
            ),
            ListTile(
              leading: const Icon(Icons.person_add_outlined),
              title: Text(tr('Add cashier', 'إضافة موظف صندوق')),
              onTap: _working ? null : () => _cashier('add'),
            ),
            FutureBuilder<List<CashierProfileRow>>(
              future: ref.read(authRepositoryProvider).getAllCashiers(),
              builder: (context, snapshot) => Column(
                children: [
                  for (final cashier in snapshot.data ?? <CashierProfileRow>[])
                    ListTile(
                      title: Text(cashier.name),
                      subtitle: Text(
                        cashier.isActive
                            ? tr('Active', 'نشط')
                            : tr('Inactive', 'غير نشط'),
                      ),
                      trailing: PopupMenuButton<String>(
                        enabled: !_working,
                        onSelected: (action) => _cashier(action, cashier),
                        itemBuilder: (_) => [
                          PopupMenuItem(
                            value: 'rename',
                            child: Text(tr('Rename', 'تعديل الاسم')),
                          ),
                          PopupMenuItem(
                            value: 'pin',
                            child: Text(
                              tr('Reset PIN', 'إعادة تعيين الرقم السري'),
                            ),
                          ),
                          PopupMenuItem(
                            value: 'activate',
                            child: Text(
                              cashier.isActive
                                  ? tr('Deactivate', 'تعطيل')
                                  : tr('Activate', 'تنشيط'),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
          if (owner && (ref.watch(demoActiveProvider).valueOrNull ?? false))
            ListTile(
              leading: const Icon(Icons.delete_sweep_outlined),
              title: Text(tr('Delete demo data', 'حذف بيانات المثال')),
              subtitle: Text(
                tr(
                  'Remove sample pharmacy products and operations permanently',
                  'حذف منتجات وعمليات الصيدلية التجريبية نهائياً',
                ),
              ),
              onTap: _working
                  ? null
                  : () => confirmAndClearDemoData(context, ref),
            ),
          const AppearanceControls(),
          AboutListTile(
            icon: const Icon(Icons.info_outline),
            applicationName: tr('Algabri POS', 'الجبري لنقاط البيع'),
            applicationVersion: '1.0.0',
            applicationIcon: Image.asset(
              'assets/branding/logo.png',
              width: 44,
              height: 44,
            ),
            applicationLegalese:
                'Copyright © 2026 Mohammed Hussein Saleh Ba Abbad · MIT',
          ),
        ],
      ),
    );
  }
}
