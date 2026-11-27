import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../app/appearance.dart';
import '../../../core/models/product_model.dart';
import '../../../core/models/sale_totals.dart';
import '../../../data/local/database_provider.dart';
import '../../../data/repositories/business_repository.dart';
import '../../../shared/widgets/field_dialog.dart';
import '../../pos/providers/product_provider.dart';

class RecordsScreen extends ConsumerStatefulWidget {
  const RecordsScreen({super.key, required this.section});
  final String section;

  @override
  ConsumerState<RecordsScreen> createState() => _RecordsState();
}

class _RecordsState extends ConsumerState<RecordsScreen> {
  late Future<Object> _data = _load();
  var _query = '';
  var _busy = false;

  Future<Object> _load() async {
    final repo = ref.read(businessRepositoryProvider);
    return switch (widget.section) {
      'categories' => await repo.categories(),
      'customers' => await repo.customers(),
      'expenses' => await repo.expenses(),
      _ => const [],
    };
  }

  void _refresh() => setState(() => _data = _load());

  Future<void> _store(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
      if (mounted) _refresh();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _edit([Customer? customer]) async {
    final tr = context.tr;
    final repo = ref.read(businessRepositoryProvider);
    if (widget.section == 'categories') {
      final value = await requestFields(
        context,
        tr('Add category', 'إضافة فئة'),
        [field(tr('Name', 'الاسم'))],
      );
      if (!mounted || value == null) return;
      await _store(() async {
        await repo.addCategory(value.single);
        if (mounted) ref.invalidate(categoriesProvider);
      });
    } else if (widget.section == 'customers') {
      final value = await requestFields(
        context,
        tr('Customer details', 'بيانات العميل'),
        [
          field(tr('Name', 'الاسم'), value: customer?.name ?? ''),
          field(
            tr('Optional phone', 'الهاتف اختياري'),
            value: customer?.phone ?? '',
            keyboard: TextInputType.phone,
          ),
        ],
      );
      if (mounted && value != null) {
        await _store(
          () => repo.saveCustomer(value[0], value[1], id: customer?.id),
        );
      }
    } else {
      final now = DateTime.now();
      final date = await showDatePicker(
        context: context,
        initialDate: now,
        firstDate: DateTime(2000),
        lastDate: now,
      );
      if (!mounted || date == null) return;
      final values =
          await requestFields(context, tr('Record expense', 'تسجيل مصروف'), [
            field(tr('Category', 'الفئة')),
            field(
              tr('Amount', 'المبلغ'),
              keyboard: const TextInputType.numberWithOptions(decimal: true),
            ),
            field(tr('Notes', 'ملاحظات')),
          ]);
      if (!mounted || values == null) return;
      await _store(
        () => repo.addExpense(
          values[0],
          parseMinor(values[1]) ?? 0,
          values[2],
          date,
        ),
      );
    }
  }

  Future<void> _customerAction(Customer customer, String action) async {
    if (action == 'edit') {
      await _edit(customer);
      return;
    }
    final tr = context.tr;
    if (action == 'delete') {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(
            tr(
              'Remove customer contact details?',
              'هل تريد حذف بيانات اتصال العميل؟',
            ),
          ),
          content: Text(
            tr(
              'Invoices remain in sales history.',
              'تبقى الفواتير في سجل المبيعات.',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(tr('Cancel', 'إلغاء')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(tr('Remove', 'حذف')),
            ),
          ],
        ),
      );
      if (mounted && confirmed == true) {
        await _store(
          () =>
              ref.read(businessRepositoryProvider).removeCustomer(customer.id),
        );
      }
      return;
    }
    final orders = (await ref.read(orderRepositoryProvider).getAll()).where(
      (order) => order.issuer?.customerId == customer.id,
    );
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(tr('Purchase history', 'سجل المشتريات')),
        children: orders.isEmpty
            ? [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(tr('No linked sales.', 'لا توجد مبيعات مرتبطة.')),
                ),
              ]
            : [
                for (final order in orders)
                  ListTile(
                    title: Text(order.invoiceNumber),
                    subtitle: Text(DateFormat.yMMMd().format(order.createdAt)),
                    trailing: Text(
                      '${order.total.toStringAsFixed(2)} ${order.issuer!.currency}',
                    ),
                  ),
              ],
      ),
    );
  }

  Future<void> _stock(Product product, bool restock) async {
    final tr = context.tr;
    final values = await requestFields(
      context,
      restock
          ? tr('Record restock', 'تسجيل توريد')
          : tr('Adjust stock', 'تعديل المخزون'),
      [
        field(
          tr('Quantity change', 'فرق الكمية'),
          keyboard: const TextInputType.numberWithOptions(signed: true),
        ),
      ],
    );
    if (!mounted || values == null) return;
    await _store(
      () => ref
          .read(businessRepositoryProvider)
          .adjustStock(
            product.id,
            int.tryParse(values.single) ?? 0,
            restock: restock,
          ),
    );
  }

  Future<void> _movements(Product product) async {
    final movements = await ref
        .read(businessRepositoryProvider)
        .stockMovements(product.id);
    if (!mounted) return;
    final tr = context.tr;
    await showDialog<void>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(tr('Stock movement history', 'سجل حركة المخزون')),
        children: [
          for (final movement in movements)
            ListTile(
              title: Text(switch (movement.reason) {
                'initial' => tr('Opening balance', 'الرصيد الافتتاحي'),
                'sale' => tr('Sale', 'بيع'),
                'return' => tr('Return', 'مرتجع'),
                'restock' => tr('Restock', 'توريد'),
                _ => tr('Adjustment', 'تعديل'),
              }),
              subtitle: Text(DateFormat.yMMMd().add_jm().format(movement.date)),
              trailing: Text('${movement.delta}'),
            ),
          if (movements.isEmpty)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(tr('No movements recorded.', 'لا توجد حركات مسجلة.')),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final inventory = widget.section == 'inventory';
    final title = switch (widget.section) {
      'categories' => tr('Categories', 'الفئات'),
      'customers' => tr('Customers', 'العملاء'),
      'expenses' => tr('Expenses', 'المصروفات'),
      _ => tr('Inventory', 'المخزون'),
    };
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      floatingActionButton: inventory
          ? null
          : FloatingActionButton(
              onPressed: _busy ? null : _edit,
              tooltip: tr('Add', 'إضافة'),
              child: const Icon(Icons.add),
            ),
      body: Column(
        children: [
          if (_busy) const LinearProgressIndicator(),
          if (widget.section == 'customers' || inventory)
            Padding(
              padding: const EdgeInsets.all(14),
              child: TextField(
                decoration: InputDecoration(
                  labelText: tr('Search', 'بحث'),
                  prefixIcon: const Icon(Icons.search),
                ),
                onChanged: (value) =>
                    setState(() => _query = value.trim().toLowerCase()),
              ),
            ),
          Expanded(
            child: inventory
                ? _inventory()
                : FutureBuilder<Object>(
                    future: _data,
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return Center(
                          child: Text(
                            tr(
                              'Could not load records.',
                              'تعذّر تحميل السجلات.',
                            ),
                          ),
                        );
                      }
                      if (!snapshot.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      final data = snapshot.data!;
                      return ListView(
                        padding: const EdgeInsets.fromLTRB(12, 12, 12, 84),
                        children: [
                          if (data is List<String>)
                            for (final name in data)
                              ListTile(
                                leading: const Icon(Icons.category_outlined),
                                title: Text(name),
                              ),
                          if (data is List<Customer>)
                            for (final customer in data.where(
                              (row) => ('${row.name} ${row.phone ?? ''}')
                                  .toLowerCase()
                                  .contains(_query),
                            ))
                              ListTile(
                                title: Text(customer.name),
                                subtitle: customer.phone == null
                                    ? null
                                    : Text(customer.phone!),
                                trailing: PopupMenuButton<String>(
                                  onSelected: (value) =>
                                      _customerAction(customer, value),
                                  itemBuilder: (_) => [
                                    PopupMenuItem(
                                      value: 'edit',
                                      child: Text(tr('Edit', 'تعديل')),
                                    ),
                                    PopupMenuItem(
                                      value: 'history',
                                      child: Text(
                                        tr('Purchase history', 'سجل المشتريات'),
                                      ),
                                    ),
                                    PopupMenuItem(
                                      value: 'delete',
                                      child: Text(
                                        tr(
                                          'Remove contact',
                                          'حذف بيانات الاتصال',
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          if (data is List<Expense>)
                            for (final expense in data)
                              ListTile(
                                title: Text(expense.category),
                                subtitle: Text(
                                  '${DateFormat.yMMMd().format(expense.date)} ${expense.notes}',
                                ),
                                trailing: Text(
                                  '${fromMinor(expense.amount).toStringAsFixed(2)} ${expense.currency}',
                                ),
                              ),
                          if (data is List && data.isEmpty)
                            Padding(
                              padding: const EdgeInsets.all(20),
                              child: Text(
                                tr('No records yet.', 'لا توجد سجلات بعد.'),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _inventory() {
    final tr = context.tr;
    return ref
        .watch(productsProvider)
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => Center(
            child: Text(tr('Could not load stock.', 'تعذّر تحميل المخزون.')),
          ),
          data: (products) {
            final filtered = products.where(
              (product) => '${product.name} ${product.sku ?? ''}'
                  .toLowerCase()
                  .contains(_query),
            );
            final stock = products.fold(
              0,
              (sum, product) => sum + toMinor(product.cost) * product.stockQty,
            );
            return ListView(
              padding: const EdgeInsets.all(12),
              children: [
                ListTile(
                  title: Text(
                    tr('Inventory value at cost', 'قيمة المخزون بالتكلفة'),
                  ),
                  trailing: Text(fromMinor(stock).toStringAsFixed(2)),
                ),
                const Divider(),
                for (final product in filtered)
                  ListTile(
                    title: Text(product.name),
                    subtitle: Text(
                      product.isOutOfStock
                          ? tr('Out of stock', 'نفد المخزون')
                          : product.isLowStock
                          ? tr('Low stock', 'المخزون منخفض')
                          : product.category,
                    ),
                    leading: Text('${product.stockQty}'),
                    trailing: PopupMenuButton<String>(
                      enabled: !_busy,
                      onSelected: (value) async {
                        if (value == 'history') {
                          await _movements(product);
                        } else {
                          await _stock(product, value == 'restock');
                        }
                      },
                      itemBuilder: (_) => [
                        PopupMenuItem(
                          value: 'restock',
                          child: Text(tr('Record restock', 'تسجيل توريد')),
                        ),
                        PopupMenuItem(
                          value: 'adjust',
                          child: Text(tr('Adjust stock', 'تعديل المخزون')),
                        ),
                        PopupMenuItem(
                          value: 'history',
                          child: Text(tr('Stock history', 'حركة المخزون')),
                        ),
                      ],
                    ),
                  ),
              ],
            );
          },
        );
  }
}
