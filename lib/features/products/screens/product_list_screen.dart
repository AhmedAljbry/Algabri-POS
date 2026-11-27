import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/appearance.dart';
import '../../../core/models/product_model.dart';
import '../../../core/models/sale_totals.dart';
import '../../../core/utils/csv_file.dart';
import '../../../data/local/database_provider.dart';
import '../../../services/local_documents.dart';
import '../../../shared/widgets/demo_banner.dart';
import '../../../shared/widgets/local_product_image.dart';
import '../../pos/providers/product_provider.dart';
import 'product_form_screen.dart';

class ProductListScreen extends ConsumerStatefulWidget {
  const ProductListScreen({super.key});

  @override
  ConsumerState<ProductListScreen> createState() => _ProductListState();
}

class _ProductListState extends ConsumerState<ProductListScreen> {
  static const _header = [
    'name',
    'category',
    'sku',
    'barcode',
    'price',
    'cost',
    'stock',
    'minimum_stock',
  ];
  var _query = '';
  var _stockOnly = false;
  var _byPrice = false;
  var _busy = false;

  void _edit([Product? product]) => showDialog<void>(
    context: context,
    builder: (_) => ProductFormScreen(product: product),
  );

  Future<void> _csv(bool import) async {
    final tr = context.tr;
    setState(() => _busy = true);
    try {
      final repo = ref.read(productRepositoryProvider);
      if (import) {
        final file = await LocalDocuments.open('text/*');
        if (file == null) return;
        final rows = CsvFile.decode(file);
        if (rows.isEmpty ||
            rows.first.join(',') != _header.join(',') ||
            rows.length > 5001) {
          throw const FormatException(
            'Use the exported product CSV header and at most 5000 rows.',
          );
        }
        final items = <Product>[];
        for (final cells in rows.skip(1)) {
          final line = items.length + 2;
          if (cells.length != _header.length) {
            throw FormatException('Invalid columns on row $line.');
          }
          final price = parseMinor(cells[4]);
          final cost = parseMinor(cells[5]);
          final stock = int.tryParse(cells[6]);
          final threshold = int.tryParse(cells[7]);
          if (price == null ||
              cost == null ||
              stock == null ||
              threshold == null) {
            throw FormatException('Invalid number on row $line.');
          }
          items.add(
            Product(
              id: '',
              name: cells[0],
              category: cells[1],
              sku: cells[2],
              barcode: cells[3].trim().isEmpty ? null : cells[3].trim(),
              price: fromMinor(price),
              cost: fromMinor(cost),
              stockQty: stock,
              minimumStock: threshold,
            ),
          );
        }
        await repo.importProducts(items);
        if (mounted) ref.invalidate(categoriesProvider);
      } else {
        final products = await repo.getAll();
        await LocalDocuments.save(
          'Algabri-products.csv',
          'text/csv',
          CsvFile.encode([
            _header,
            for (final product in products)
              [
                product.name,
                product.category,
                product.sku,
                product.barcode,
                product.price.toStringAsFixed(2),
                product.cost.toStringAsFixed(2),
                product.stockQty,
                product.minimumStock,
              ],
          ]),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${tr('CSV operation failed', 'تعذّرت عملية CSV')} · $error',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final products = ref.watch(productsProvider);
    final currency =
        ref.watch(saleSettingsProvider).valueOrNull?.currency ?? '';
    return Scaffold(
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        title: Text(tr('Products', 'المنتجات')),
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) async {
              if (value == 'import' || value == 'export') {
                await _csv(value == 'import');
              } else {
                setState(() {
                  if (value == 'price') {
                    _byPrice = !_byPrice;
                  }
                  if (value == 'stock') {
                    _stockOnly = !_stockOnly;
                  }
                });
              }
            },
            enabled: !_busy,
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'price',
                child: Text(tr('Switch price sort', 'تغيير ترتيب الأسعار')),
              ),
              PopupMenuItem(
                value: 'stock',
                child: Text(
                  tr('Toggle low-stock filter', 'تصفية المخزون المنخفض'),
                ),
              ),
              PopupMenuItem(
                value: 'import',
                child: Text(tr('Import CSV', 'استيراد CSV')),
              ),
              PopupMenuItem(
                value: 'export',
                child: Text(tr('Export CSV', 'تصدير CSV')),
              ),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _busy ? null : () => _edit(),
        tooltip: tr('Add product', 'إضافة منتج'),
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          const DemoBanner(),
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              onChanged: (text) =>
                  setState(() => _query = text.trim().toLowerCase()),
              decoration: InputDecoration(
                labelText: tr('Search products', 'البحث عن المنتجات'),
                prefixIcon: const Icon(Icons.search),
              ),
            ),
          ),
          if (_busy) const LinearProgressIndicator(),
          Expanded(
            child: products.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => Center(
                child: Text(
                  tr('Could not load products.', 'تعذّر تحميل المنتجات.'),
                ),
              ),
              data: (products) {
                final filtered = products
                    .where(
                      (product) =>
                          (!_stockOnly ||
                              product.isLowStock ||
                              product.isOutOfStock) &&
                          [
                            product.name,
                            product.category,
                            product.sku ?? '',
                            product.barcode ?? '',
                          ].any((text) => text.toLowerCase().contains(_query)),
                    )
                    .toList();
                if (_byPrice) {
                  filtered.sort((a, b) => a.price.compareTo(b.price));
                }
                if (filtered.isEmpty) {
                  return Center(
                    child: Text(tr('No products found.', 'لا توجد منتجات.')),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 84),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final p = filtered[index];
                    return ListTile(
                      leading: SizedBox(
                        width: 44,
                        height: 44,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LocalProductImage(
                            filename: p.imageFilename,
                            fallback: const Icon(Icons.inventory_2_outlined),
                          ),
                        ),
                      ),
                      title: Text(p.name),
                      subtitle: Text(
                        '${p.category} · ${p.stockQty} ${tr('in stock', 'متوفر')}',
                      ),
                      trailing: Text('${p.price.toStringAsFixed(2)} $currency'),
                      onTap: () => _edit(p),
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
