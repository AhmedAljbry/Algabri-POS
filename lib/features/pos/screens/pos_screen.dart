import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../../app/appearance.dart';
import '../../../core/models/product_model.dart';
import '../../../core/models/sale_totals.dart';
import '../../../data/local/database_provider.dart';
import '../../../shared/widgets/barcode_scanner_dialog.dart';
import '../../../shared/widgets/demo_banner.dart';
import '../../../shared/widgets/local_product_image.dart';
import '../../checkout/providers/checkout_provider.dart';
import '../providers/cart_provider.dart';
import '../providers/product_provider.dart';

class PosScreen extends ConsumerStatefulWidget {
  const PosScreen({super.key});

  @override
  ConsumerState<PosScreen> createState() => _PosScreenState();
}

class _PosScreenState extends ConsumerState<PosScreen> {
  final _search = TextEditingController();
  String? _category;
  bool _busy = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _message(String message) => ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(SnackBar(content: Text(message)));

  void _add(Product product) {
    if (!ref.read(cartProvider.notifier).addItem(product)) {
      _message(context.tr('Available stock reached.', 'بلغت الكمية المتوفرة.'));
    }
  }

  Future<void> _barcode(String value) async {
    if (value.trim().isEmpty) return;
    try {
      final product = await ref
          .read(productRepositoryProvider)
          .getByBarcode(value);
      if (!mounted) return;
      if (product == null) {
        _message(
          context.tr(
            'No product matches that barcode.',
            'لا يوجد منتج بهذا الباركود.',
          ),
        );
      } else {
        _add(product);
        _search.clear();
        setState(() {});
      }
    } catch (error) {
      if (mounted) _message(error.toString());
    }
  }

  Future<void> _scan() async {
    final result = await showBarcodeScannerDialog(context);
    if (mounted && result != null) await _barcode(result);
  }

  Future<void> _suspend() async {
    setState(() => _busy = true);
    final cart = ref.read(cartProvider.notifier);
    final pending = ref.read(activeDraftProvider);
    try {
      await ref
          .read(businessRepositoryProvider)
          .suspend(pending ?? const Uuid().v4(), ref.read(cartProvider));
      if (!mounted) return;
      cart.clear();
      ref.read(activeDraftProvider.notifier).state = null;
      _message(context.tr('Sale suspended.', 'تم تعليق البيع.'));
    } catch (error) {
      if (mounted) _message(error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resume() async {
    try {
      final repo = ref.read(businessRepositoryProvider);
      final drafts = await repo.suspended();
      if (!mounted) return;
      final tr = context.tr;
      final id = await showDialog<String>(
        context: context,
        builder: (context) => SimpleDialog(
          title: Text(tr('Suspended sales', 'المبيعات المعلّقة')),
          children: drafts.isEmpty
              ? [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      tr('No suspended sales.', 'لا توجد مبيعات معلّقة.'),
                    ),
                  ),
                ]
              : [
                  for (final draft in drafts)
                    SimpleDialogOption(
                      onPressed: () => Navigator.pop(context, draft.id),
                      child: Text(
                        '${MaterialLocalizations.of(context).formatShortDate(draft.date)} · ${draft.itemCount} '
                        '${tr('items', 'أصناف')}',
                      ),
                    ),
                ],
        ),
      );
      if (!mounted || id == null) return;
      final items = await repo.resume(id);
      if (!mounted) return;
      ref.read(cartProvider.notifier).restore(items);
      ref.read(activeDraftProvider.notifier).state = id;
    } catch (error) {
      if (mounted) _message(error.toString());
    }
  }

  Future<void> _clear() async {
    final id = ref.read(activeDraftProvider);
    if (id != null) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(
            context.tr(
              'Discard this suspended sale?',
              'هل تريد إلغاء البيع المعلّق؟',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(context.tr('Keep', 'احتفاظ')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(context.tr('Discard', 'إلغاء البيع')),
            ),
          ],
        ),
      );
      if (!mounted || confirmed != true) return;
      try {
        await ref.read(businessRepositoryProvider).discardSuspended(id);
      } catch (error) {
        if (mounted) _message(error.toString());
        return;
      }
    }
    if (!mounted) return;
    ref.read(activeDraftProvider.notifier).state = null;
    ref.read(cartProvider.notifier).clear();
  }

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final cart = ref.watch(cartProvider);
    final categories =
        ref.watch(categoriesProvider).valueOrNull ?? const <String>[];
    final products = ref.watch(productsProvider);
    final sales = ref.watch(saleSettingsProvider).valueOrNull;
    final wide = MediaQuery.sizeOf(context).width >= 820;
    final total = sales == null
        ? null
        : SaleTotals.calculate(
            cart,
            taxBasisPoints: sales.taxBasisPoints,
            taxIncluded: sales.taxIncluded,
          );
    final money = total == null
        ? ''
        : '${fromMinor(total.totalMinor).toStringAsFixed(2)} ${sales!.currency}';
    final quantity = cart.fold<int>(0, (sum, item) => sum + item.quantity);
    final catalog = Column(
      children: [
        const DemoBanner(),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _search,
                  onChanged: (_) => setState(() {}),
                  onSubmitted: _barcode,
                  textInputAction: TextInputAction.go,
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search),
                    labelText: tr(
                      'Search or enter barcode',
                      'ابحث أو أدخل الباركود',
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filledTonal(
                onPressed: _scan,
                icon: const Icon(Icons.qr_code_scanner),
                tooltip: tr('Scan barcode', 'مسح الباركود'),
              ),
            ],
          ),
        ),
        if (categories.isNotEmpty)
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                for (final category in <String?>[null, ...categories])
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 6),
                    child: ChoiceChip(
                      label: Text(category ?? tr('All', 'الكل')),
                      selected: category == _category,
                      onSelected: (_) => setState(() => _category = category),
                    ),
                  ),
              ],
            ),
          ),
        Expanded(
          child: products.when(
            data: (products) {
              final search = _search.text.trim().toLowerCase();
              final filtered = products
                  .where(
                    (product) =>
                        (_category == null || product.category == _category) &&
                        (search.isEmpty ||
                            product.name.toLowerCase().contains(search) ||
                            (product.barcode?.toLowerCase().contains(search) ??
                                false) ||
                            (product.sku?.toLowerCase().contains(search) ??
                                false)),
                  )
                  .toList();
              if (filtered.isEmpty) {
                return Center(
                  child: Text(tr('No products found.', 'لا توجد منتجات.')),
                );
              }
              return GridView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: filtered.length,
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 210,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  mainAxisExtent: 155,
                ),
                itemBuilder: (context, index) {
                  final product = filtered[index];
                  return Card(
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: product.isOutOfStock || _busy
                          ? null
                          : () => _add(product),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: LocalProductImage(
                              filename: product.imageFilename,
                              fallback: const Icon(Icons.inventory_2_outlined),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  product.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  '${product.price.toStringAsFixed(2)} ${sales?.currency ?? ''}',
                                ),
                                Text(
                                  product.isOutOfStock
                                      ? tr('Out of stock', 'نفد المخزون')
                                      : '${product.stockQty} ${tr('in stock', 'متوفر')}',
                                  style: Theme.of(context).textTheme.labelSmall,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, _) => Center(
              child: Text(
                tr('Could not load products.', 'تعذّر تحميل المنتجات.'),
              ),
            ),
          ),
        ),
      ],
    );
    return Scaffold(
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        title: Text(tr('Point of sale', 'نقاط البيع')),
        actions: [
          IconButton(
            onPressed: _busy || cart.isNotEmpty ? null : _resume,
            icon: const Icon(Icons.restore),
            tooltip: tr('Resume suspended sale', 'استئناف بيع معلّق'),
          ),
          IconButton(
            onPressed: _busy || cart.isEmpty ? null : _suspend,
            icon: const Icon(Icons.pause_circle_outline),
            tooltip: tr('Suspend sale', 'تعليق البيع'),
          ),
        ],
      ),
      body: wide
          ? Row(
              children: [
                Expanded(flex: 3, child: catalog),
                const VerticalDivider(width: 1),
                Expanded(flex: 2, child: _basket(context)),
              ],
            )
          : catalog,
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.all(12),
        child: FilledButton.icon(
          onPressed: cart.isEmpty || _busy
              ? null
              : () async {
                  if (!wide) {
                    await showModalBottomSheet<void>(
                      context: context,
                      isScrollControlled: true,
                      builder: (context) => SafeArea(
                        child: FractionallySizedBox(
                          heightFactor: .75,
                          child: Column(
                            children: [
                              Expanded(child: _basket(context)),
                              FilledButton(
                                onPressed: () => Navigator.pop(context),
                                child: Text(context.tr('Done', 'تم')),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }
                  if (!context.mounted || ref.read(cartProvider).isEmpty) {
                    return;
                  }
                  final draft = ref.read(activeDraftProvider);
                  ref.read(checkoutProvider.notifier).reset(requestId: draft);
                  context.push('/checkout');
                },
          icon: const Icon(Icons.shopping_cart_outlined),
          label: Text(
            '${tr('Checkout', 'إتمام البيع')} · $quantity${money.isEmpty ? '' : ' · $money'}',
          ),
        ),
      ),
    );
  }

  Widget _basket(BuildContext context) => Consumer(
    builder: (context, ref, child) {
      final items = ref.watch(cartProvider);
      final cart = ref.read(cartProvider.notifier);
      final tr = context.tr;
      return Column(
        children: [
          ListTile(
            title: Text(tr('Basket', 'السلة')),
            trailing: IconButton(
              tooltip: tr('Cancel sale', 'إلغاء البيع'),
              icon: const Icon(Icons.delete_outline),
              onPressed: items.isEmpty ? null : _clear,
            ),
          ),
          Expanded(
            child: ListView(
              children: [
                for (final item in items)
                  ListTile(
                    title: Text(item.product.name),
                    subtitle: Text(item.subtotal.toStringAsFixed(2)),
                    trailing: Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        IconButton(
                          onPressed: () => cart.decrementItem(item.product.id),
                          icon: const Icon(Icons.remove),
                        ),
                        Text('${item.quantity}'),
                        IconButton(
                          onPressed: () => _add(item.product),
                          icon: const Icon(Icons.add),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      );
    },
  );
}
