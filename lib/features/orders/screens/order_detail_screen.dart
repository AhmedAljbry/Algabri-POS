import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:printing/printing.dart';

import '../../../app/appearance.dart';
import '../../../core/models/order_model.dart';
import '../../../core/utils/pdf_generator.dart';
import '../../../data/local/database_provider.dart';
import '../../../shared/widgets/field_dialog.dart';
import '../../auth/providers/auth_provider.dart';
import '../providers/order_provider.dart';

final refundReferenceProvider = FutureProvider.autoDispose
    .family<String?, String>(
      (ref, id) => ref.watch(businessRepositoryProvider).refundReference(id),
    );

class OrderDetailScreen extends ConsumerStatefulWidget {
  const OrderDetailScreen({super.key, required this.orderId});
  final String orderId;

  @override
  ConsumerState<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends ConsumerState<OrderDetailScreen> {
  var _busy = false;

  Future<void> _output(Order order, bool print, String? reference) async {
    final settings = ref.read(settingsRepositoryProvider);
    final tr = context.tr;
    setState(() => _busy = true);
    try {
      final sale = await settings.saleSettings();
      final bytes = await PdfGenerator.generate(
        order: order,
        storeName: await settings.getStoreName(),
        storeAddress: await settings.getStoreAddress(),
        vatNumber: await settings.getVatNumber(),
        width: sale.receiptWidth,
        language: sale.receiptLanguage,
        refundReference: reference,
      );
      final filename = '${reference ?? order.invoiceNumber}.pdf';
      if (print) {
        await Printing.layoutPdf(
          name: filename,
          dynamicLayout: false,
          onLayout: (_) async => bytes,
        );
      } else {
        await Printing.sharePdf(bytes: bytes, filename: filename);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr('Could not prepare the receipt.', 'تعذّر تجهيز الإيصال.'),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _refund(Order order) async {
    final tr = context.tr;
    final values = await requestFields(
      context,
      tr('Record full return', 'تسجيل مرتجع كامل'),
      [field(tr('Reason', 'السبب'))],
      description: tr(
        'Confirm that the refund was completed and the items can be returned to stock.',
        'تأكد من إتمام رد المبلغ ومن إمكانية إعادة الأصناف إلى المخزون.',
      ),
      confirmLabel: tr('Confirm return', 'تأكيد المرتجع'),
    );
    if (values == null || !mounted) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(businessRepositoryProvider)
          .refund(order.id, values.single);
      if (mounted) ref.invalidate(refundReferenceProvider(order.id));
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

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final order = ref.watch(orderByIdProvider(widget.orderId));
    final reference = ref.watch(refundReferenceProvider(widget.orderId));
    final owner = ref.watch(authProvider).role == 'owner';
    return Scaffold(
      appBar: AppBar(title: Text(tr('Sale details', 'تفاصيل البيع'))),
      body: order.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(
          child: Text(tr('Could not load receipt.', 'تعذّر تحميل الإيصال.')),
        ),
        data: (order) {
          if (order == null) {
            return Center(
              child: Text(tr('Sale unavailable.', 'عملية البيع غير متاحة.')),
            );
          }
          String money(double amount) =>
              '${amount.toStringAsFixed(2)} ${order.issuer?.currency ?? 'SAR'}';
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 780),
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Text(
                    order.invoiceNumber,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  Text(
                    '${DateFormat.yMMMd().add_jm().format(order.createdAt)} · ${order.cashierName}',
                  ),
                  const SizedBox(height: 12),
                  for (final item in order.items)
                    ListTile(
                      title: Text(item.productName),
                      subtitle: Text(
                        '${item.quantity} × ${money(item.productPrice)}',
                      ),
                      trailing: Text(money(item.subtotal)),
                    ),
                  const Divider(),
                  ListTile(
                    title: Text(tr('Subtotal', 'المجموع الفرعي')),
                    trailing: Text(money(order.subtotal)),
                  ),
                  ListTile(
                    title: Text(tr('VAT', 'الضريبة')),
                    trailing: Text(money(order.taxAmount)),
                  ),
                  ListTile(
                    title: Text(tr('Total', 'الإجمالي')),
                    trailing: Text(money(order.total)),
                  ),
                  ListTile(
                    title: Text(tr('Payment', 'طريقة الدفع')),
                    trailing: Text(
                      PdfGenerator.paymentLabel(
                        order.paymentMethod,
                        arabic: context.isArabic,
                      ),
                    ),
                  ),
                  if (reference.valueOrNull case final refNumber?)
                    ListTile(
                      leading: const Icon(Icons.assignment_return_outlined),
                      title: Text(tr('Return recorded', 'تم تسجيل المرتجع')),
                      trailing: Text(refNumber),
                    ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton.icon(
                        onPressed: _busy
                            ? null
                            : () => _output(order, false, null),
                        icon: const Icon(Icons.share_outlined),
                        label: Text(tr('Share receipt', 'مشاركة الإيصال')),
                      ),
                      OutlinedButton.icon(
                        onPressed: _busy
                            ? null
                            : () => _output(order, true, null),
                        icon: const Icon(Icons.print_outlined),
                        label: Text(tr('Print receipt', 'طباعة الإيصال')),
                      ),
                      if (owner &&
                          reference.hasValue &&
                          reference.valueOrNull == null)
                        OutlinedButton(
                          onPressed: _busy ? null : () => _refund(order),
                          child: Text(tr('Record return', 'تسجيل مرتجع')),
                        ),
                      if (reference.valueOrNull case final refNumber?)
                        OutlinedButton(
                          onPressed: _busy
                              ? null
                              : () => _output(order, false, refNumber),
                          child: Text(
                            tr('Share return record', 'مشاركة سجل المرتجع'),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
