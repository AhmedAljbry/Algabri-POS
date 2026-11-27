import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../app/appearance.dart';

class BusinessHome extends StatelessWidget {
  const BusinessHome({super.key});

  @override
  Widget build(BuildContext context) {
    final sections = [
      (
        'categories',
        Icons.category_outlined,
        context.tr('Categories', 'الفئات'),
      ),
      (
        'inventory',
        Icons.warehouse_outlined,
        context.tr('Inventory', 'المخزون'),
      ),
      ('customers', Icons.people_outline, context.tr('Customers', 'العملاء')),
      (
        'expenses',
        Icons.account_balance_wallet_outlined,
        context.tr('Expenses', 'المصروفات'),
      ),
      ('reports', Icons.analytics_outlined, context.tr('Reports', 'التقارير')),
      (
        'backup',
        Icons.save_alt,
        context.tr('Backup and restore', 'النسخ الاحتياطي والاستعادة'),
      ),
    ];
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Business', 'النشاط التجاري'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final section in sections)
            Card(
              child: ListTile(
                leading: Icon(section.$2),
                title: Text(section.$3),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push('/business/${section.$1}'),
              ),
            ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.group_outlined),
              title: Text(context.tr('Cashiers', 'موظفو الصندوق')),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.go('/settings'),
            ),
          ),
        ],
      ),
    );
  }
}
