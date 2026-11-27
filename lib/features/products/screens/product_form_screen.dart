import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/appearance.dart';
import '../../../core/models/product_model.dart';
import '../../../core/models/sale_totals.dart';
import '../../../data/local/database_provider.dart';
import '../../../services/product_image_service.dart';
import '../../../shared/widgets/barcode_scanner_dialog.dart';
import '../../../shared/widgets/local_product_image.dart';

class ProductFormScreen extends ConsumerStatefulWidget {
  const ProductFormScreen({super.key, this.product, this.initialBarcode});
  final Product? product;
  final String? initialBarcode;

  @override
  ConsumerState<ProductFormScreen> createState() => _ProductFormState();
}

class _ProductFormState extends ConsumerState<ProductFormScreen> {
  late final _name = TextEditingController(text: widget.product?.name ?? '');
  late final _price = TextEditingController(
    text: widget.product?.price.toStringAsFixed(2) ?? '',
  );
  late final _cost = TextEditingController(
    text: widget.product?.cost.toStringAsFixed(2) ?? '0',
  );
  late final _sku = TextEditingController(text: widget.product?.sku ?? '');
  late final _barcode = TextEditingController(
    text: widget.product?.barcode ?? widget.initialBarcode ?? '',
  );
  late final _stock = TextEditingController(
    text: '${widget.product?.stockQty ?? 0}',
  );
  late final _minimum = TextEditingController(
    text: '${widget.product?.minimumStock ?? 4}',
  );
  late String _category = widget.product?.category ?? 'Other';
  File? _image;
  var _removeImage = false;
  var _busy = false;
  String? _error;

  @override
  void dispose() {
    for (final controller in [
      _name,
      _price,
      _cost,
      _sku,
      _barcode,
      _stock,
      _minimum,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    String? staged;
    final images = ref.read(productImageServiceProvider);
    final repo = ref.read(productRepositoryProvider);
    try {
      final price = parseMinor(_price.text);
      final cost = parseMinor(_cost.text);
      final stock = int.tryParse(_stock.text);
      final minimum = int.tryParse(_minimum.text);
      if (price == null || cost == null || stock == null || minimum == null) {
        throw const FormatException(
          'Enter valid price, cost and stock values.',
        );
      }
      if (_image case final image?) staged = await images.saveImage(image);
      final product = Product(
        id: widget.product?.id ?? '',
        name: _name.text,
        price: fromMinor(price),
        cost: fromMinor(cost),
        sku: _sku.text.trim(),
        barcode: _barcode.text.trim().isEmpty ? null : _barcode.text.trim(),
        stockQty: stock,
        minimumStock: minimum,
        category: _category,
        imageFilename:
            staged ?? (_removeImage ? null : widget.product?.imageFilename),
      );
      if (widget.product case final original?) {
        await repo.updateProduct(product, expectedStock: original.stockQty);
      } else {
        await repo.createProduct(product);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (staged != null) await images.deleteImage(staged);
      if (mounted) {
        setState(() {
          _busy = false;
          _error = error.toString();
        });
      }
    }
  }

  Future<void> _archive() async {
    final tr = context.tr;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Archive this product?', 'هل تريد أرشفة المنتج؟')),
        content: Text(
          tr(
            'Previous invoices keep their product details.',
            'تحتفظ الفواتير السابقة بتفاصيل المنتج.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr('Cancel', 'إلغاء')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(tr('Archive', 'أرشفة')),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(productRepositoryProvider)
          .deleteProduct(widget.product!.id);
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = error.toString();
        });
      }
    }
  }

  Future<void> _pick(bool camera) async {
    try {
      final service = ref.read(productImageServiceProvider);
      final file = await (camera
          ? service.pickFromCamera()
          : service.pickFromGallery());
      if (file != null && mounted) {
        setState(() {
          _image = file;
          _removeImage = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = context.tr(
            'Could not open the image.',
            'تعذّر فتح الصورة.',
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final categories = {
      _category,
      ...(ref.watch(categoriesProvider).valueOrNull ?? <String>[]),
    };
    final currency =
        ref.watch(saleSettingsProvider).valueOrNull?.currency ?? 'SAR';
    return Dialog(
      child: PopScope(
        canPop: !_busy,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 540),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                widget.product == null
                    ? tr('Add product', 'إضافة منتج')
                    : tr('Edit product', 'تعديل المنتج'),
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              _input(_name, tr('Product name', 'اسم المنتج')),
              _input(_sku, tr('SKU', 'رمز الصنف')),
              _input(
                _barcode,
                tr('Barcode', 'الباركود'),
                trailing: IconButton(
                  onPressed: _busy
                      ? null
                      : () async {
                          final value = await showBarcodeScannerDialog(context);
                          if (value != null && mounted) _barcode.text = value;
                        },
                  icon: const Icon(Icons.qr_code_scanner),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: DropdownButtonFormField<String>(
                  initialValue: _category,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: tr('Category', 'الفئة'),
                  ),
                  items: [
                    for (final category in categories)
                      DropdownMenuItem(value: category, child: Text(category)),
                  ],
                  onChanged: _busy
                      ? null
                      : (value) => setState(() => _category = value!),
                ),
              ),
              _input(
                _price,
                tr('Selling price ($currency)', 'سعر البيع ($currency)'),
                numeric: true,
              ),
              _input(
                _cost,
                tr('Purchase cost ($currency)', 'تكلفة الشراء ($currency)'),
                numeric: true,
              ),
              _input(
                _stock,
                tr('Current stock', 'المخزون الحالي'),
                numeric: true,
              ),
              _input(
                _minimum,
                tr('Low-stock threshold', 'حد المخزون المنخفض'),
                numeric: true,
              ),
              if (_image != null ||
                  (!_removeImage && widget.product?.imageFilename != null))
                SizedBox(
                  height: 90,
                  child: _image != null
                      ? Image.file(_image!, fit: BoxFit.contain)
                      : LocalProductImage(
                          filename: widget.product?.imageFilename,
                          fallback: const SizedBox.shrink(),
                        ),
                ),
              Wrap(
                spacing: 4,
                children: [
                  TextButton.icon(
                    onPressed: _busy ? null : () => _pick(false),
                    icon: const Icon(Icons.image_outlined),
                    label: Text(tr('Gallery', 'المعرض')),
                  ),
                  TextButton.icon(
                    onPressed: _busy ? null : () => _pick(true),
                    icon: const Icon(Icons.camera_alt_outlined),
                    label: Text(tr('Camera', 'الكاميرا')),
                  ),
                  if (_image != null ||
                      (!_removeImage && widget.product?.imageFilename != null))
                    TextButton(
                      onPressed: _busy
                          ? null
                          : () => setState(() {
                              _image = null;
                              _removeImage = true;
                            }),
                      child: Text(tr('Remove image', 'حذف الصورة')),
                    ),
                ],
              ),
              if (_error != null)
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              FilledButton(
                onPressed: _busy ? null : _save,
                child: Text(tr('Save product', 'حفظ المنتج')),
              ),
              if (widget.product != null)
                TextButton(
                  onPressed: _busy ? null : _archive,
                  child: Text(tr('Archive product', 'أرشفة المنتج')),
                ),
              TextButton(
                onPressed: _busy ? null : () => Navigator.pop(context),
                child: Text(tr('Cancel', 'إلغاء')),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _input(
    TextEditingController controller,
    String label, {
    bool numeric = false,
    Widget? trailing,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: TextField(
      controller: controller,
      enabled: !_busy,
      keyboardType: numeric
          ? const TextInputType.numberWithOptions(decimal: true)
          : null,
      decoration: InputDecoration(labelText: label, suffixIcon: trailing),
    ),
  );
}
