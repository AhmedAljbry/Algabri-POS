import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../app/appearance.dart';
import '../../../core/models/sale_totals.dart';
import '../../../core/utils/csv_file.dart';
import '../../../core/utils/pdf_generator.dart';
import '../../../data/local/database_provider.dart';
import '../../../data/repositories/business_repository.dart';
import '../../../services/local_documents.dart';
import '../../pos/providers/product_provider.dart';

class ReportScreen extends ConsumerStatefulWidget {
  const ReportScreen({super.key, this.dashboard = false});
  final bool dashboard;

  @override
  ConsumerState<ReportScreen> createState() => _ReportState();
}

class _ReportState extends ConsumerState<ReportScreen> {
  late DateTimeRange _range = _lastDays(1);
  late Future<BusinessReport> _report = _load();
  String? _currency;
  bool _working = false;

  DateTimeRange _lastDays(int days) {
    final now = DateTime.now();
    return DateTimeRange(
      start: DateTime(now.year, now.month, now.day - days + 1),
      end: DateTime(now.year, now.month, now.day + 1),
    );
  }

  Future<BusinessReport> _load() async {
    final currency =
        _currency ?? (await ref.read(saleSettingsProvider.future)).currency;
    return ref
        .read(businessRepositoryProvider)
        .report(_range.start, _range.end, currency);
  }

  void _select(DateTimeRange range) {
    setState(() {
      _range = range;
      _report = _load();
    });
  }

  Future<void> _custom() async {
    final now = DateTime.now();
    final selected = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: now,
    );
    if (selected != null && mounted) {
      final end = selected.end;
      _select(
        DateTimeRange(
          start: selected.start,
          end: DateTime(end.year, end.month, end.day + 1),
        ),
      );
    }
  }

  List<List<Object>> _summary(
    BusinessReport report,
    BuildContext context,
    String currency,
  ) {
    final tr = context.tr;
    String money(int minor) =>
        '${fromMinor(minor).toStringAsFixed(2)} $currency';
    return [
      [
        tr('Net sales excluding VAT', 'صافي المبيعات دون الضريبة'),
        money(report.revenue),
      ],
      [tr('Completed sales', 'المبيعات المكتملة'), report.sales],
      [
        tr(
          'Average completed sale including VAT',
          'متوسط البيع المكتمل شامل الضريبة',
        ),
        money(
          report.sales == 0
              ? 0
              : (report.grossCompleted / report.sales).round(),
        ),
      ],
      [
        tr('Returns including VAT', 'المرتجعات شاملة الضريبة'),
        money(report.refunds),
      ],
      [tr('Return count', 'عدد المرتجعات'), report.refundCount],
      [
        tr('Estimated gross profit', 'إجمالي الربح التقديري'),
        money(report.grossProfit),
      ],
      [tr('Recorded expenses', 'المصروفات المسجلة'), money(report.expenses)],
      [
        tr('Estimated operating result', 'النتيجة التشغيلية التقديرية'),
        money(report.grossProfit - report.expenses),
      ],
      if (currency ==
          (ref.read(saleSettingsProvider).valueOrNull?.currency ?? 'SAR'))
        [
          tr('Current inventory value at cost', 'قيمة المخزون الحالي بالتكلفة'),
          money(report.stockValue),
        ],
    ];
  }

  List<(String, Map<String, int>, bool)> _breakdowns(
    BusinessReport report,
    BuildContext context,
  ) => [
    (
      context.tr('Payments including VAT', 'المدفوعات شاملة الضريبة'),
      {
        for (final entry in report.byPayment.entries)
          PdfGenerator.paymentLabel(entry.key, arabic: context.isArabic):
              entry.value,
      },
      true,
    ),
    (
      context.tr('Cashiers including VAT', 'موظفو الصندوق شامل الضريبة'),
      report.byCashier,
      true,
    ),
    (
      context.tr(
        'Category revenue excluding VAT',
        'إيرادات الفئات دون الضريبة',
      ),
      report.byCategory,
      true,
    ),
    (
      context.tr('Top products by net units', 'المنتجات الأكثر بيعًا بالصافي'),
      report.byProduct,
      false,
    ),
  ];

  Future<void> _export(BusinessReport report, String currency, bool pdf) async {
    final rtl = context.isArabic;
    final title = context.tr('Sales report', 'تقرير المبيعات');
    final rows = <List<Object>>[
      [
        title,
        '${DateFormat('yyyy-MM-dd').format(_range.start)} · '
            '${DateFormat('yyyy-MM-dd').format(_range.end.subtract(const Duration(milliseconds: 1)))}',
      ],
      ..._summary(report, context, currency),
      for (final section in _breakdowns(report, context)) ...[
        [section.$1, ''],
        for (final entry in section.$2.entries)
          [
            entry.key,
            section.$3
                ? '${fromMinor(entry.value).toStringAsFixed(2)} $currency'
                : entry.value,
          ],
      ],
    ];
    setState(() => _working = true);
    try {
      if (pdf) {
        final font = pw.Font.ttf(
          await rootBundle.load('assets/fonts/DejaVuSans.ttf'),
        );
        final doc = pw.Document(
          title: 'Algabri POS sales report',
          creator: 'Algabri POS',
        );
        doc.addPage(
          pw.MultiPage(
            pageFormat: PdfPageFormat.a4,
            theme: pw.ThemeData.withFont(base: font),
            textDirection: rtl ? pw.TextDirection.rtl : pw.TextDirection.ltr,
            maxPages: 100,
            build: (_) => [
              pw.Text(title, style: const pw.TextStyle(fontSize: 20)),
              pw.SizedBox(height: 12),
              for (final row in rows)
                pw.Padding(
                  padding: const pw.EdgeInsets.symmetric(vertical: 3),
                  child: pw.Text('${row[0]}   ${row[1]}'),
                ),
            ],
          ),
        );
        await LocalDocuments.save(
          'Algabri-report.pdf',
          'application/pdf',
          await doc.save(),
        );
      } else {
        await LocalDocuments.save(
          'Algabri-report.csv',
          'text/csv',
          CsvFile.encode(rows),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              context.tr(
                'Could not export the report.',
                'تعذّر تصدير التقرير.',
              ),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final base = ref.watch(saleSettingsProvider).valueOrNull?.currency ?? 'SAR';
    final currency = _currency ?? base;
    final inventory = ref.watch(productsProvider).valueOrNull ?? [];
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.dashboard
              ? tr('Dashboard', 'لوحة المعلومات')
              : tr('Reports', 'التقارير'),
        ),
        actions: [
          IconButton(
            tooltip: tr('Refresh', 'تحديث'),
            onPressed: () => _select(_range),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: FutureBuilder<BusinessReport>(
        future: _report,
        builder: (context, snapshot) {
          final report = snapshot.data;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  OutlinedButton(
                    onPressed: () => _select(_lastDays(1)),
                    child: Text(tr('Today', 'اليوم')),
                  ),
                  OutlinedButton(
                    onPressed: () => _select(_lastDays(7)),
                    child: Text(tr('7 days', '٧ أيام')),
                  ),
                  OutlinedButton(
                    onPressed: () => _select(_lastDays(30)),
                    child: Text(tr('30 days', '٣٠ يومًا')),
                  ),
                  OutlinedButton(
                    onPressed: _custom,
                    child: Text(tr('Custom period', 'فترة مخصصة')),
                  ),
                  DropdownButton<String>(
                    value: currency,
                    items: [
                      for (final value in {
                        currency,
                        base,
                        'SAR',
                        'AED',
                        'USD',
                        'EUR',
                      })
                        DropdownMenuItem(value: value, child: Text(value)),
                    ],
                    onChanged: (value) {
                      _currency = value;
                      _select(_range);
                    },
                  ),
                ],
              ),
              Text(
                '${DateFormat.yMMMd().format(_range.start)} – '
                '${DateFormat.yMMMd().format(_range.end.subtract(const Duration(milliseconds: 1)))}',
              ),
              if (snapshot.connectionState == ConnectionState.waiting ||
                  _working)
                const LinearProgressIndicator(),
              if (snapshot.hasError)
                Text(tr('Could not load reports.', 'تعذّر تحميل التقارير.')),
              if (snapshot.connectionState == ConnectionState.done &&
                  report != null) ...[
                for (final row in _summary(report, context, currency))
                  ListTile(
                    title: Text('${row[0]}'),
                    trailing: Text('${row[1]}'),
                  ),
                Text(
                  tr(
                    'Profit estimates depend on the purchase costs entered before each sale.',
                    'تعتمد تقديرات الأرباح على تكاليف الشراء المسجلة قبل كل عملية بيع.',
                  ),
                ),
                for (final section in _breakdowns(report, context))
                  if (section.$2.isNotEmpty)
                    ExpansionTile(
                      title: Text(section.$1),
                      children: [
                        for (final entry
                            in (section.$2.entries.toList()
                                  ..sort((a, b) => b.value.compareTo(a.value)))
                                .take(30))
                          ListTile(
                            title: Text(entry.key),
                            trailing: Text(
                              section.$3
                                  ? '${fromMinor(entry.value).toStringAsFixed(2)} $currency'
                                  : '${entry.value}',
                            ),
                          ),
                      ],
                    ),
                ExpansionTile(
                  title: Text(tr('Low stock', 'المخزون المنخفض')),
                  children: [
                    for (final product in inventory.where(
                      (item) => item.isLowStock || item.isOutOfStock,
                    ))
                      ListTile(
                        title: Text(product.name),
                        trailing: Text('${product.stockQty}'),
                      ),
                  ],
                ),
                Wrap(
                  spacing: 8,
                  children: [
                    OutlinedButton(
                      onPressed: _working
                          ? null
                          : () => _export(report, currency, false),
                      child: Text(tr('Export CSV', 'تصدير CSV')),
                    ),
                    OutlinedButton(
                      onPressed: _working
                          ? null
                          : () => _export(report, currency, true),
                      child: Text(tr('Export PDF', 'تصدير PDF')),
                    ),
                    if (widget.dashboard)
                      TextButton(
                        onPressed: () => context.push('/business/reports'),
                        child: Text(tr('Open reports', 'فتح التقارير')),
                      ),
                  ],
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}
