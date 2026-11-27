import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/appearance.dart';
import '../../../core/utils/pdf_generator.dart';
import '../providers/order_provider.dart';

class OrderListScreen extends ConsumerStatefulWidget {
  const OrderListScreen({super.key});

  @override
  ConsumerState<OrderListScreen> createState() => _OrderListState();
}

class _OrderListState extends ConsumerState<OrderListScreen> {
  var _search = '';
  var _days = 0;

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final earliest = _days == 0
        ? null
        : DateTime(today.year, today.month, today.day - _days + 1);
    return Scaffold(
      resizeToAvoidBottomInset: false,
      appBar: AppBar(title: Text(tr('Sales history', 'سجل المبيعات'))),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              onChanged: (query) =>
                  setState(() => _search = query.trim().toLowerCase()),
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                labelText: tr('Search invoice number', 'البحث برقم الفاتورة'),
              ),
            ),
          ),
          Wrap(
            spacing: 8,
            children: [
              for (final option in [
                (0, tr('All', 'الكل')),
                (1, tr('Today', 'اليوم')),
                (7, tr('7 days', '٧ أيام')),
                (30, tr('30 days', '٣٠ يومًا')),
              ])
                ChoiceChip(
                  label: Text(option.$2),
                  selected: _days == option.$1,
                  onSelected: (_) => setState(() => _days = option.$1),
                ),
            ],
          ),
          Expanded(
            child: ref
                .watch(ordersProvider)
                .when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (_, _) => Center(
                    child: Text(
                      tr('Could not load sales.', 'تعذّر تحميل المبيعات.'),
                    ),
                  ),
                  data: (orders) {
                    final visible = orders
                        .where(
                          (order) =>
                              order.invoiceNumber.toLowerCase().contains(
                                _search,
                              ) &&
                              (earliest == null ||
                                  !order.createdAt.isBefore(earliest)),
                        )
                        .toList();
                    if (visible.isEmpty) {
                      return Center(
                        child: Text(tr('No sales found.', 'لا توجد مبيعات.')),
                      );
                    }
                    return ListView.builder(
                      itemCount: visible.length,
                      itemBuilder: (context, index) {
                        final order = visible[index];
                        return ListTile(
                          leading: const Icon(Icons.receipt_long_outlined),
                          title: Text(order.invoiceNumber),
                          subtitle: Text(
                            '${DateFormat.yMMMd().format(order.createdAt)} · '
                            '${PdfGenerator.paymentLabel(order.paymentMethod, arabic: context.isArabic)}',
                          ),
                          trailing: Text(
                            '${order.total.toStringAsFixed(2)} ${order.issuer?.currency ?? 'SAR'}',
                          ),
                          onTap: () => context.push('/orders/${order.id}'),
                        );
                      },
                    );
                  },
                ),
          ),
        ],
      ),
    );
  }
}
