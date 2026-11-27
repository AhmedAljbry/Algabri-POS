import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:flutter/services.dart';

import '../core/auth/local_session.dart';
import '../core/models/order_model.dart';
import '../data/local/database.dart';
import '../data/repositories/settings_repository.dart';
import 'product_image_service.dart';

typedef _DemoProductSeed = ({
  String id,
  String name,
  String category,
  String sku,
  String barcode,
  int priceMinor,
  int costMinor,
  int stock,
  int minimumStock,
  String assetName,
});

class DemoDataService {
  DemoDataService(
    this._db,
    this._session,
    this._settings,
    this._images,
  );

  static const stateKey = 'demo_state';
  static const stateActive = 'active';
  static const stateDismissed = 'dismissed';

  final AppDatabase _db;
  final LocalSession _session;
  final SettingsRepository _settings;
  final ProductImageService _images;

  static const _products = <_DemoProductSeed>[
    (
      id: 'demo-prod-01',
      name: 'مسكن ألم 500 ملغ (24 قرص) | Paracetamol 500mg',
      category: 'مسكنات | Pain Relief',
      sku: 'PHM-001',
      barcode: '6285001001011',
      priceMinor: 1200,
      costMinor: 750,
      stock: 48,
      minimumStock: 10,
      assetName: 'pain_relief.png',
    ),
    (
      id: 'demo-prod-02',
      name: 'كريم مضاد حيوي 15 جم | Antibiotic Cream 15g',
      category: 'إسعافات أولية | First Aid',
      sku: 'PHM-002',
      barcode: '6285001001028',
      priceMinor: 2450,
      costMinor: 1600,
      stock: 18,
      minimumStock: 6,
      assetName: 'antibiotic_cream.png',
    ),
    (
      id: 'demo-prod-03',
      name: 'فيتامين سي فوار 1000 ملغ | Vitamin C 1000mg',
      category: 'فيتامينات | Vitamins',
      sku: 'PHM-003',
      barcode: '6285001001035',
      priceMinor: 3200,
      costMinor: 2100,
      stock: 30,
      minimumStock: 8,
      assetName: 'vitamin_c.png',
    ),
    (
      id: 'demo-prod-04',
      name: 'شراب مهدئ للسعال 120 مل | Cough Syrup 120ml',
      category: 'أدوية البرد | Cold & Allergy',
      sku: 'PHM-004',
      barcode: '6285001001042',
      priceMinor: 2800,
      costMinor: 1850,
      stock: 22,
      minimumStock: 6,
      assetName: 'cough_syrup.png',
    ),
    (
      id: 'demo-prod-05',
      name: 'أقراص مضادة للحساسية 10 ملغ | Allergy Relief 10mg',
      category: 'أدوية البرد | Cold & Allergy',
      sku: 'PHM-005',
      barcode: '6285001001059',
      priceMinor: 1950,
      costMinor: 1200,
      stock: 5,
      minimumStock: 8,
      assetName: 'allergy_tabs.png',
    ),
    (
      id: 'demo-prod-06',
      name: 'واقي شمس SPF 50+ | Sunscreen SPF 50+',
      category: 'العناية بالبشرة | Skincare',
      sku: 'PHM-006',
      barcode: '6285001001066',
      priceMinor: 6800,
      costMinor: 4400,
      stock: 14,
      minimumStock: 5,
      assetName: 'sunscreen.png',
    ),
    (
      id: 'demo-prod-07',
      name: 'لوشن مرطب للبشرة 200 مل | Moisturizing Lotion 200ml',
      category: 'العناية بالبشرة | Skincare',
      sku: 'PHM-007',
      barcode: '6285001001073',
      priceMinor: 4900,
      costMinor: 3200,
      stock: 20,
      minimumStock: 5,
      assetName: 'moisturizer.png',
    ),
    (
      id: 'demo-prod-08',
      name: 'طقم إسعافات أولية وضمادات | First Aid & Bandages Kit',
      category: 'إسعافات أولية | First Aid',
      sku: 'PHM-008',
      barcode: '6285001001080',
      priceMinor: 3500,
      costMinor: 2200,
      stock: 16,
      minimumStock: 4,
      assetName: 'first_aid.png',
    ),
    (
      id: 'demo-prod-09',
      name: 'ميزان حرارة رقمي | Digital Thermometer',
      category: 'إسعافات أولية | First Aid',
      sku: 'PHM-009',
      barcode: '6285001001097',
      priceMinor: 4200,
      costMinor: 2600,
      stock: 4,
      minimumStock: 5,
      assetName: 'thermometer.png',
    ),
    (
      id: 'demo-prod-10',
      name: 'معقم يدين طبي 250 مل | Medical Hand Sanitizer 250ml',
      category: 'العناية الشخصية | Personal Care',
      sku: 'PHM-010',
      barcode: '6285001001103',
      priceMinor: 1500,
      costMinor: 900,
      stock: 40,
      minimumStock: 10,
      assetName: 'hand_sanitizer.png',
    ),
    (
      id: 'demo-prod-11',
      name: 'معجون أسنان للأسنان الحساسة | Sensitive Toothpaste',
      category: 'العناية الشخصية | Personal Care',
      sku: 'PHM-011',
      barcode: '6285001001110',
      priceMinor: 1850,
      costMinor: 1150,
      stock: 32,
      minimumStock: 8,
      assetName: 'toothpaste.png',
    ),
    (
      id: 'demo-prod-12',
      name: 'كبسولات فيتامين د3 (60 كبسولة) | Vitamin D3 5000 IU',
      category: 'فيتامينات | Vitamins',
      sku: 'PHM-012',
      barcode: '6285001001127',
      priceMinor: 5400,
      costMinor: 3600,
      stock: 25,
      minimumStock: 6,
      assetName: 'vitamin_d3.png',
    ),
  ];

  Future<bool> isDemoActive() async {
    return (await _db.settingsDao.getValue(stateKey)) == stateActive;
  }

  Future<bool> seedIfNeeded({
    Future<Uint8List?> Function(String assetPath)? assetLoader,
  }) async {
    final owner = _session.requireOwner();

    final existingState = await _db.settingsDao.getValue(stateKey);
    if (existingState == stateDismissed || existingState == stateActive) {
      return false;
    }

    final existingProducts = await _db
        .customSelect('SELECT 1 FROM products LIMIT 1')
        .get();
    if (existingProducts.isNotEmpty) {
      return false;
    }

    final copiedImages = <String, String?>{};
    for (final product in _products) {
      copiedImages[product.id] = await _materializeAsset(
        product.assetName,
        assetLoader: assetLoader,
      );
    }

    final now = DateTime.now();
    final nowMs = now.millisecondsSinceEpoch;
    final yesterdayMs = now
        .subtract(const Duration(days: 1, hours: 2))
        .millisecondsSinceEpoch;
    final twoDaysAgoMs = now
        .subtract(const Duration(days: 2, hours: 3))
        .millisecondsSinceEpoch;

    final saleSettings = await _settings.saleSettings();
    final storeName = await _settings.getStoreName();
    final storeAddress = await _settings.getStoreAddress();
    final vatNumber = await _settings.getVatNumber();

    await _db.transaction(() async {
      final categories = {for (final p in _products) p.category};
      for (final category in categories) {
        await _db.customStatement(
          'INSERT OR IGNORE INTO categories(name) VALUES (?)',
          [category],
        );
      }

      for (final product in _products) {
        await _db.into(_db.products).insert(
              ProductsCompanion.insert(
                id: product.id,
                name: product.name,
                price: product.priceMinor / 100.0,
                priceMinor: Value(product.priceMinor),
                costMinor: Value(product.costMinor),
                minimumStock: Value(product.minimumStock),
                sku: Value(product.sku),
                barcode: Value(product.barcode),
                category: product.category,
                stockQty: Value(product.stock),
                imageFilename: Value(copiedImages[product.id]),
                createdAt: twoDaysAgoMs,
                updatedAt: nowMs,
              ),
            );
        await _db.customStatement(
          'INSERT INTO stock_movements(product_id, delta, reason, actor, created_at) '
          'VALUES (?, ?, ?, ?, ?)',
          [product.id, product.stock, 'demo_seed', owner.id, twoDaysAgoMs],
        );
      }

      final customers = [
        ('demo-cust-01', 'أحمد محمد | Ahmed Mohammed', '0501234567'),
        ('demo-cust-02', 'سارة العلي | Sara Al-Ali', '0559876543'),
        ('demo-cust-03', 'خالد الحربي | Khalid Al-Harbi', '0543217890'),
      ];
      for (final customer in customers) {
        await _db.customStatement(
          'INSERT INTO customers(id, name, phone, created_at) VALUES (?, ?, ?, ?)',
          [customer.$1, customer.$2, customer.$3, twoDaysAgoMs],
        );
      }

      // Seed 5 realistic pharmacy orders (4 completed, 1 refunded)
      await _insertDemoOrder(
        orderId: 'demo-order-01',
        invoiceNumber: 'INV-00001',
        owner: owner,
        paymentMethod: 'cash',
        amountReceivedMinor: 5000,
        createdAt: nowMs - 1000 * 60 * 45,
        customerId: 'demo-cust-01',
        storeName: storeName,
        storeAddress: storeAddress,
        vatNumber: vatNumber,
        currency: saleSettings.currency,
        taxBasisPoints: saleSettings.taxBasisPoints,
        taxIncluded: saleSettings.taxIncluded,
        lines: const [
          (
            itemId: 'demo-item-01',
            productId: 'demo-prod-01',
            name: 'مسكن ألم 500 ملغ (24 قرص) | Paracetamol 500mg',
            category: 'مسكنات | Pain Relief',
            priceMinor: 1200,
            costMinor: 750,
            qty: 2,
          ),
          (
            itemId: 'demo-item-02',
            productId: 'demo-prod-10',
            name: 'معقم يدين طبي 250 مل | Medical Hand Sanitizer 250ml',
            category: 'العناية الشخصية | Personal Care',
            priceMinor: 1500,
            costMinor: 900,
            qty: 1,
          ),
        ],
      );

      await _insertDemoOrder(
        orderId: 'demo-order-02',
        invoiceNumber: 'INV-00002',
        owner: owner,
        paymentMethod: 'card',
        amountReceivedMinor: null,
        createdAt: nowMs - 1000 * 60 * 25,
        customerId: 'demo-cust-02',
        storeName: storeName,
        storeAddress: storeAddress,
        vatNumber: vatNumber,
        currency: saleSettings.currency,
        taxBasisPoints: saleSettings.taxBasisPoints,
        taxIncluded: saleSettings.taxIncluded,
        lines: const [
          (
            itemId: 'demo-item-03',
            productId: 'demo-prod-06',
            name: 'واقي شمس SPF 50+ | Sunscreen SPF 50+',
            category: 'العناية بالبشرة | Skincare',
            priceMinor: 6800,
            costMinor: 4400,
            qty: 1,
          ),
          (
            itemId: 'demo-item-04',
            productId: 'demo-prod-03',
            name: 'فيتامين سي فوار 1000 ملغ | Vitamin C 1000mg',
            category: 'فيتامينات | Vitamins',
            priceMinor: 3200,
            costMinor: 2100,
            qty: 1,
          ),
        ],
      );

      await _insertDemoOrder(
        orderId: 'demo-order-03',
        invoiceNumber: 'INV-00003',
        owner: owner,
        paymentMethod: 'bank_transfer',
        amountReceivedMinor: null,
        createdAt: nowMs - 1000 * 60 * 10,
        customerId: 'demo-cust-03',
        storeName: storeName,
        storeAddress: storeAddress,
        vatNumber: vatNumber,
        currency: saleSettings.currency,
        taxBasisPoints: saleSettings.taxBasisPoints,
        taxIncluded: saleSettings.taxIncluded,
        lines: const [
          (
            itemId: 'demo-item-05',
            productId: 'demo-prod-12',
            name: 'كبسولات فيتامين د3 (60 كبسولة) | Vitamin D3 5000 IU',
            category: 'فيتامينات | Vitamins',
            priceMinor: 5400,
            costMinor: 3600,
            qty: 2,
          ),
        ],
      );

      await _insertDemoOrder(
        orderId: 'demo-order-04',
        invoiceNumber: 'INV-00004',
        owner: owner,
        paymentMethod: 'cash',
        amountReceivedMinor: 10000,
        createdAt: yesterdayMs,
        customerId: null,
        storeName: storeName,
        storeAddress: storeAddress,
        vatNumber: vatNumber,
        currency: saleSettings.currency,
        taxBasisPoints: saleSettings.taxBasisPoints,
        taxIncluded: saleSettings.taxIncluded,
        lines: const [
          (
            itemId: 'demo-item-06',
            productId: 'demo-prod-04',
            name: 'شراب مهدئ للسعال 120 مل | Cough Syrup 120ml',
            category: 'أدوية البرد | Cold & Allergy',
            priceMinor: 2800,
            costMinor: 1850,
            qty: 1,
          ),
          (
            itemId: 'demo-item-07',
            productId: 'demo-prod-08',
            name: 'طقم إسعافات أولية وضمادات | First Aid & Bandages Kit',
            category: 'إسعافات أولية | First Aid',
            priceMinor: 3500,
            costMinor: 2200,
            qty: 1,
          ),
          (
            itemId: 'demo-item-08',
            productId: 'demo-prod-11',
            name: 'معجون أسنان للأسنان الحساسة | Sensitive Toothpaste',
            category: 'العناية الشخصية | Personal Care',
            priceMinor: 1850,
            costMinor: 1150,
            qty: 1,
          ),
        ],
      );

      await _insertDemoOrder(
        orderId: 'demo-order-05',
        invoiceNumber: 'INV-00005',
        owner: owner,
        paymentMethod: 'cash',
        amountReceivedMinor: 5000,
        createdAt: twoDaysAgoMs,
        customerId: null,
        storeName: storeName,
        storeAddress: storeAddress,
        vatNumber: vatNumber,
        currency: saleSettings.currency,
        taxBasisPoints: saleSettings.taxBasisPoints,
        taxIncluded: saleSettings.taxIncluded,
        lines: const [
          (
            itemId: 'demo-item-09',
            productId: 'demo-prod-09',
            name: 'ميزان حرارة رقمي | Digital Thermometer',
            category: 'إسعافات أولية | First Aid',
            priceMinor: 4200,
            costMinor: 2600,
            qty: 1,
          ),
        ],
      );

      // Mark demo-order-05 as refunded to showcase return workflow & reports
      await _db.customStatement(
        'INSERT INTO refunds(order_id, reference, reason, actor, created_at) '
        'VALUES (?, ?, ?, ?, ?)',
        [
          'demo-order-05',
          'RF-DEMO-001',
          'استبدال المنتج | Customer exchange',
          owner.id,
          yesterdayMs,
        ],
      );
      await _db.customStatement(
        'INSERT INTO stock_movements(product_id, delta, reason, actor, created_at) '
        'VALUES (?, ?, ?, ?, ?)',
        ['demo-prod-09', 1, 'refund:INV-00005', owner.id, yesterdayMs],
      );

      // Seed 1 suspended sale for immediate testing of "Resume Sale"
      await _db.customStatement(
        'INSERT INTO suspended_sales(id, actor, payload, created_at) VALUES (?, ?, ?, ?)',
        [
          'demo-draft-01',
          owner.id,
          jsonEncode([
            {'id': 'demo-prod-02', 'quantity': 1, 'discount': 0},
            {'id': 'demo-prod-07', 'quantity': 1, 'discount': 0},
          ]),
          nowMs - 1000 * 60 * 15,
        ],
      );

      // Seed 3 pharmacy expenses
      final expenses = [
        (
          'demo-exp-01',
          'مشتريات موردين | Supplier Restock',
          125000,
          'توريد أدوية ومستحضرات | Pharmacy stock replenishment',
          twoDaysAgoMs,
        ),
        (
          'demo-exp-02',
          'كهرباء ومياه | Utilities',
          32000,
          'فاتورة الكهرباء الشهرية | Monthly electricity bill',
          yesterdayMs,
        ),
        (
          'demo-exp-03',
          'تغليف ومستلزمات | Packaging',
          15000,
          'أكياس وورق فواتير حراري | Bags & thermal receipt rolls',
          nowMs - 1000 * 60 * 90,
        ),
      ];
      for (final exp in expenses) {
        await _db.customStatement(
          'INSERT INTO expenses(id, category, amount_minor, currency, notes, spent_at) '
          'VALUES (?, ?, ?, ?, ?, ?)',
          [exp.$1, exp.$2, exp.$3, saleSettings.currency, exp.$4, exp.$5],
        );
      }

      await _db.settingsDao.setValue('invoice_counter', '5');
      await _db.settingsDao.setValue(stateKey, stateActive);
      await _db.audit(owner.id, 'demo.seed', 'demo-pharmacy', nowMs);
    });

    return true;
  }

  Future<void> clearDemoData() async {
    final owner = _session.requireOwner();
    final nowMs = DateTime.now().millisecondsSinceEpoch;

    final imageRows = await _db
        .customSelect(
          "SELECT image_filename FROM products WHERE id LIKE 'demo-%' AND image_filename IS NOT NULL",
        )
        .get();
    final imageFiles = [
      for (final row in imageRows) row.readNullable<String>('image_filename'),
    ].whereType<String>().toList();

    await _db.transaction(() async {
      await _db.customStatement(
        "DELETE FROM refunds WHERE order_id LIKE 'demo-%'",
      );
      await _db.customStatement(
        "DELETE FROM sale_item_costs WHERE item_id LIKE 'demo-%'",
      );
      await _db.customStatement(
        "DELETE FROM order_items WHERE id LIKE 'demo-%' OR order_id LIKE 'demo-%'",
      );
      await _db.customStatement("DELETE FROM orders WHERE id LIKE 'demo-%'");
      await _db.customStatement(
        "DELETE FROM stock_movements WHERE product_id LIKE 'demo-%'",
      );
      await _db.customStatement(
        "DELETE FROM suspended_sales WHERE id LIKE 'demo-%'",
      );
      await _db.customStatement("DELETE FROM expenses WHERE id LIKE 'demo-%'");
      await _db.customStatement("DELETE FROM customers WHERE id LIKE 'demo-%'");
      await _db.customStatement("DELETE FROM products WHERE id LIKE 'demo-%'");
      await _db.customStatement(
        "DELETE FROM audit_events WHERE record_id LIKE 'demo-%'",
      );
      await _db.settingsDao.setValue(stateKey, stateDismissed);
      await _db.audit(owner.id, 'demo.clear', 'demo-pharmacy', nowMs);
    });

    for (final filename in imageFiles) {
      try {
        await _images.deleteImage(filename);
      } catch (_) {
        // Best-effort file cleanup.
      }
    }
  }

  Future<String?> _materializeAsset(
    String assetName, {
    Future<Uint8List?> Function(String assetPath)? assetLoader,
  }) async {
    try {
      final assetPath = 'assets/demo/pharmacy/$assetName';
      final bytes = assetLoader != null
          ? await assetLoader(assetPath)
          : (await rootBundle.load(assetPath)).buffer.asUint8List();
      if (bytes == null || bytes.isEmpty) return null;
      final targetName = 'demo_$assetName';
      final targetPath = await _images.resolveImagePath(targetName);
      final file = File(targetPath);
      await file.writeAsBytes(bytes, flush: true);
      return targetName;
    } catch (_) {
      return null;
    }
  }

  Future<void> _insertDemoOrder({
    required String orderId,
    required String invoiceNumber,
    required LocalIdentity owner,
    required String paymentMethod,
    required int? amountReceivedMinor,
    required int createdAt,
    required String? customerId,
    required String storeName,
    required String storeAddress,
    required String vatNumber,
    required String currency,
    required int taxBasisPoints,
    required bool taxIncluded,
    required List<
      ({
        String itemId,
        String productId,
        String name,
        String category,
        int priceMinor,
        int costMinor,
        int qty,
      })
    > lines,
  }) async {
    var grossMinor = 0;
    for (final line in lines) {
      grossMinor += line.priceMinor * line.qty;
    }
    final subtotalMinor = taxIncluded
        ? (grossMinor * 10000 / (10000 + taxBasisPoints)).round()
        : grossMinor;
    final taxMinor = taxIncluded
        ? grossMinor - subtotalMinor
        : (grossMinor * taxBasisPoints / 10000).round();
    final totalMinor = subtotalMinor + taxMinor;

    final changeMinor = amountReceivedMinor != null
        ? amountReceivedMinor - totalMinor
        : null;

    final issuer = InvoiceIssuer(
      name: storeName,
      address: storeAddress,
      vatNumber: vatNumber,
      currency: currency,
      taxBasisPoints: taxBasisPoints,
      taxIncluded: taxIncluded,
      discountMinor: 0,
      customerId: customerId,
    );

    await _db.into(_db.orders).insert(
          OrdersCompanion.insert(
            id: orderId,
            invoiceNumber: invoiceNumber,
            issuer: Value(jsonEncode(issuer.toJson())),
            cashierId: Value(owner.id),
            cashierName: owner.name,
            subtotalMinor: Value(subtotalMinor),
            taxMinor: Value(taxMinor),
            totalMinor: Value(totalMinor),
            subtotal: subtotalMinor / 100.0,
            taxAmount: taxMinor / 100.0,
            total: totalMinor / 100.0,
            paymentMethod: paymentMethod,
            amountReceived: Value(
              amountReceivedMinor != null ? amountReceivedMinor / 100.0 : null,
            ),
            changeAmount: Value(
              changeMinor != null ? changeMinor / 100.0 : null,
            ),
            previousHash: const Value('0'),
            createdAt: createdAt,
          ),
        );

    for (final line in lines) {
      final lineTotalMinor = line.priceMinor * line.qty;
      await _db.into(_db.orderItems).insert(
            OrderItemsCompanion.insert(
              id: line.itemId,
              orderId: orderId,
              productId: line.productId,
              productName: line.name,
              unitPriceMinor: Value(line.priceMinor),
              subtotalMinor: Value(lineTotalMinor),
              productPrice: line.priceMinor / 100.0,
              quantity: line.qty,
              subtotal: lineTotalMinor / 100.0,
            ),
          );
      await _db.customStatement(
        'INSERT INTO sale_item_costs(item_id, cost_minor, category) VALUES (?, ?, ?)',
        [line.itemId, line.costMinor, line.category],
      );
      await _db.customStatement(
        'INSERT INTO stock_movements(product_id, delta, reason, actor, created_at) '
        'VALUES (?, ?, ?, ?, ?)',
        [line.productId, -line.qty, 'sale:$invoiceNumber', owner.id, createdAt],
      );
    }

    await _db.audit(owner.id, 'order.create', orderId, createdAt);
  }
}
