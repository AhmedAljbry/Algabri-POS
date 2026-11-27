import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/appearance.dart';
import '../../../core/models/sale_totals.dart';
import '../../../data/local/database_provider.dart';
import '../../pos/providers/cart_provider.dart';
import '../providers/checkout_provider.dart';

final _customerOptions =
    FutureProvider.autoDispose<List<({String id, String name})>>(
      (ref) => ref.watch(businessRepositoryProvider).customerOptions(),
    );

class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key});

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  final _cash = TextEditingController();
  var _payment = 'cash';
  var _discount = 0;
  String? _customer;
  var _confirmedExternal = false;

  @override
  void dispose() {
    _cash.dispose();
    super.dispose();
  }

  Future<void> _complete() async {
    await ref
        .read(checkoutProvider.notifier)
        .processOrder(
          paymentMethod: _payment,
          amountReceived: _payment == 'cash'
              ? fromMinor(parseMinor(_cash.text) ?? 0)
              : null,
          customerId: _customer,
          discountMinor: _discount,
        );
    if (!mounted) return;
    final state = ref.read(checkoutProvider);
    if (state.status == CheckoutStatus.success) {
      ref.read(activeDraftProvider.notifier).state = null;
      context.go('/checkout/success');
    } else if (state.status == CheckoutStatus.error) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(state.errorMessage ?? 'Checkout failed')),
      );
    }
  }

  Future<int?> _editDiscount(int current, int maximum) async {
    var input = fromMinor(current).toStringAsFixed(2);
    return showDialog<int>(
      context: context,
      builder: (context) {
        final tr = context.tr;
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final value = parseMinor(input);
            final minor = value != null && value <= maximum ? value : null;
            return AlertDialog(
              title: Text(tr('Discount amount', 'قيمة الخصم')),
              content: TextFormField(
                initialValue: input,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  helperText: tr(
                    'Up to ${fromMinor(maximum).toStringAsFixed(2)}',
                    'حتى ${fromMinor(maximum).toStringAsFixed(2)}',
                  ),
                ),
                onChanged: (value) => setDialogState(() => input = value),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(tr('Cancel', 'إلغاء')),
                ),
                FilledButton(
                  onPressed: minor == null
                      ? null
                      : () => Navigator.pop(context, minor),
                  child: Text(tr('Apply', 'تطبيق')),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final items = ref.watch(cartProvider);
    final checkout = ref.watch(checkoutProvider);
    final working = checkout.status == CheckoutStatus.processing;
    final settings = ref.watch(saleSettingsProvider);
    final customers = ref.watch(_customerOptions).valueOrNull ?? [];
    return PopScope(
      canPop: !working,
      child: Scaffold(
        appBar: AppBar(title: Text(tr('Checkout', 'إتمام البيع'))),
        body: SafeArea(
          child: settings.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, _) => Center(
              child: Text(
                tr(
                  'Could not load sales settings.',
                  'تعذّر تحميل إعدادات المبيعات.',
                ),
              ),
            ),
            data: (settings) {
              final gross = items.fold(
                0,
                (sum, item) => sum + item.subtotalMinor,
              );
              if (_discount > gross) _discount = gross;
              final totals = SaleTotals.calculate(
                items,
                taxBasisPoints: settings.taxBasisPoints,
                taxIncluded: settings.taxIncluded,
                discountMinor: _discount,
              );
              String money(int minor) =>
                  '${fromMinor(minor).toStringAsFixed(2)} ${settings.currency}';
              final receivedMinor = parseMinor(_cash.text);
              final canComplete =
                  items.isNotEmpty &&
                  !working &&
                  (_payment == 'cash'
                      ? receivedMinor != null &&
                            receivedMinor >= totals.totalMinor
                      : _confirmedExternal);
              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      Text(
                        tr('Sale items', 'أصناف البيع'),
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      for (final line in items)
                        ListTile(
                          title: Text(
                            '${line.quantity} × ${line.product.name}',
                          ),
                          subtitle: line.discountMinor > 0
                              ? Text(
                                  tr(
                                    'Discount ${money(line.discountMinor)}',
                                    'خصم ${money(line.discountMinor)}',
                                  ),
                                )
                              : null,
                          trailing: Text(money(line.subtotalMinor)),
                          onTap: working
                              ? null
                              : () async {
                                  final discount = await _editDiscount(
                                    line.discountMinor,
                                    toMinor(line.product.price) * line.quantity,
                                  );
                                  if (discount != null && mounted) {
                                    ref
                                        .read(cartProvider.notifier)
                                        .discountItem(
                                          line.product.id,
                                          discount,
                                        );
                                  }
                                },
                        ),
                      const Divider(),
                      ListTile(
                        title: Text(tr('Invoice discount', 'خصم الفاتورة')),
                        trailing: Text(money(_discount)),
                        onTap: working || items.isEmpty
                            ? null
                            : () async {
                                final discount = await _editDiscount(
                                  _discount,
                                  gross,
                                );
                                if (discount != null && mounted) {
                                  setState(() => _discount = discount);
                                }
                              },
                      ),
                      ListTile(
                        title: Text(tr('Subtotal', 'المجموع الفرعي')),
                        trailing: Text(money(totals.subtotalMinor)),
                      ),
                      ListTile(
                        title: Text(tr('VAT', 'ضريبة القيمة المضافة')),
                        trailing: Text(money(totals.taxMinor)),
                      ),
                      ListTile(
                        title: Text(tr('Total', 'الإجمالي')),
                        trailing: Text(
                          money(totals.totalMinor),
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<String>(
                        initialValue: _payment,
                        decoration: InputDecoration(
                          labelText: tr('Payment method', 'طريقة الدفع'),
                        ),
                        items: [
                          DropdownMenuItem(
                            value: 'cash',
                            child: Text(tr('Cash', 'نقدًا')),
                          ),
                          DropdownMenuItem(
                            value: 'card_external',
                            child: Text(
                              tr(
                                'External card payment',
                                'دفع بالبطاقة عبر جهاز خارجي',
                              ),
                            ),
                          ),
                          DropdownMenuItem(
                            value: 'bank_transfer',
                            child: Text(tr('Bank transfer', 'تحويل بنكي')),
                          ),
                        ],
                        onChanged: working
                            ? null
                            : (method) => setState(() {
                                _payment = method!;
                                _confirmedExternal = false;
                              }),
                      ),
                      const SizedBox(height: 12),
                      if (customers.isNotEmpty) ...[
                        DropdownButtonFormField<String>(
                          initialValue: _customer ?? '',
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: tr(
                              'Customer (optional)',
                              'العميل (اختياري)',
                            ),
                          ),
                          items: [
                            DropdownMenuItem(
                              value: '',
                              child: Text(tr('Walk-in', 'عميل عابر')),
                            ),
                            for (final option in customers)
                              DropdownMenuItem(
                                value: option.id,
                                child: Text(option.name),
                              ),
                          ],
                          onChanged: working
                              ? null
                              : (value) => setState(
                                  () => _customer = value == '' ? null : value,
                                ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      if (_payment == 'cash') ...[
                        TextField(
                          controller: _cash,
                          enabled: !working,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: InputDecoration(
                            labelText: tr('Cash received', 'النقد المستلم'),
                          ),
                          onChanged: (_) => setState(() {}),
                        ),
                        if (receivedMinor != null &&
                            receivedMinor >= totals.totalMinor)
                          ListTile(
                            title: Text(tr('Change', 'الباقي')),
                            trailing: Text(
                              money(receivedMinor - totals.totalMinor),
                            ),
                          ),
                      ] else
                        CheckboxListTile(
                          controlAffinity: ListTileControlAffinity.leading,
                          value: _confirmedExternal,
                          title: Text(
                            tr(
                              'I verified the payment outside Algabri POS.',
                              'تحققت من الدفع خارج تطبيق الجبري.',
                            ),
                          ),
                          onChanged: working
                              ? null
                              : (value) => setState(
                                  () => _confirmedExternal = value ?? false,
                                ),
                        ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: canComplete ? _complete : null,
                        icon: const Icon(Icons.check),
                        label: Text(tr('Record sale', 'تسجيل البيع')),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
