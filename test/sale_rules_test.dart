import 'dart:convert';

import 'package:algabri_pos/core/models/cart_item_model.dart';
import 'package:algabri_pos/core/models/order_model.dart';
import 'package:algabri_pos/core/models/product_model.dart';
import 'package:algabri_pos/core/models/sale_totals.dart';
import 'package:algabri_pos/core/utils/csv_file.dart';
import 'package:algabri_pos/core/utils/pdf_generator.dart';
import 'package:algabri_pos/core/utils/zatca_tlv.dart';
import 'package:algabri_pos/services/backup_codec.dart';
import 'package:flutter_test/flutter_test.dart';

const product = Product(
  id: 'p',
  name: 'تمر',
  price: 19.99,
  category: 'Food',
  stockQty: 7,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'calculates line and invoice discounts with exclusive VAT in minor units',
    () {
      final total = SaleTotals.calculate(
        const [CartItem(product: product, quantity: 3, discountMinor: 97)],
        taxBasisPoints: 1500,
        taxIncluded: false,
        discountMinor: 500,
      );
      expect(total.subtotalMinor, 5400);
      expect(total.taxMinor, 810);
      expect(total.totalMinor, 6210);
    },
  );

  test('separates inclusive VAT and accepts Arabic decimal entry', () {
    final total = SaleTotals.calculate(
      const [CartItem(product: product, quantity: 1)],
      taxBasisPoints: 1500,
      taxIncluded: true,
    );
    expect(total.subtotalMinor, 1738);
    expect(total.taxMinor, 261);
    expect(total.totalMinor, 1999);
    expect(parseMinor('١٩٫٩٩'), 1999);
    expect(parseMinor('19.999'), isNull);
    expect(parseMinor('NaN'), isNull);
  });

  test('round-trips quoted fields and escapes spreadsheet formulas', () {
    final original = [
      ['name', 'notes'],
      ['Al, "Food"', 'first\nsecond'],
    ];
    expect(CsvFile.decode(CsvFile.encode(original)), original);
    expect(
      CsvFile.decode(
        CsvFile.encode([
          ['=1+1'],
        ]),
      ).single.single,
      "'=1+1",
    );
  });

  test('QR tags use UTF-8 byte lengths and reject invalid values', () {
    final encoded = ZatcaTlv.toBase64(
      sellerName: 'الجبري',
      vatNumber: '300000000000003',
      timestamp: '2026-11-26T12:00:00Z',
      total: '115.00',
      vatAmount: '15.00',
    );
    final bytes = base64Decode(encoded);
    final values = <int, String>{};
    var offset = 0;
    while (offset < bytes.length) {
      final length = bytes[offset + 1];
      values[bytes[offset]] = utf8.decode(
        bytes.sublist(offset + 2, offset + 2 + length),
      );
      offset += 2 + length;
    }
    expect(bytes[1], utf8.encode('الجبري').length);
    expect(values, {
      1: 'الجبري',
      2: '300000000000003',
      3: '2026-11-26T12:00:00Z',
      4: '115.00',
      5: '15.00',
    });
    expect(
      () => ZatcaTlv.toBase64(
        sellerName: 'a' * 256,
        vatNumber: '300000000000003',
        timestamp: '2026-11-26T12:00:00Z',
        total: '115.00',
        vatAmount: '15.00',
      ),
      throwsFormatException,
    );
  });

  test(
    'generates both thermal PDF formats, including Arabic receipt data',
    () async {
      final order = Order(
        id: 'o',
        invoiceNumber: 'INV-20261126-001',
        cashierName: 'QA',
        subtotal: 100,
        taxAmount: 15,
        total: 115,
        paymentMethod: 'cash',
        createdAt: DateTime.utc(2026, 11, 26),
        items: const [
          OrderItem(
            id: 'l',
            productId: 'p',
            productName: 'تمر',
            productPrice: 100,
            quantity: 1,
            subtotal: 100,
          ),
        ],
      );
      for (final (width, language) in [(58, 'en'), (80, 'ar')]) {
        final bytes = await PdfGenerator.generate(
          order: order,
          storeName: 'الجبري',
          vatNumber: '300000000000003',
          width: width,
          language: language,
        );
        expect(utf8.decode(bytes.take(5).toList()), '%PDF-');
        expect(bytes.length, greaterThan(5000));
      }
    },
  );

  test(
    'encrypted backup authenticates its contents and rejects other passwords',
    () async {
      const password = 'a backup password kept in a vault';
      const payload = '{"schema":5,"record":"private sample"}';
      final data = await BackupCodec.seal(payload, password);
      expect(utf8.decode(data), isNot(contains('private sample')));
      expect(await BackupCodec.open(data, password), payload);
      await expectLater(
        BackupCodec.open(data, 'different backup password'),
        throwsFormatException,
      );
      final changed = jsonDecode(utf8.decode(data)) as Map<String, dynamic>;
      changed['payload'] = 'AAAA';
      await expectLater(
        BackupCodec.open(utf8.encode(jsonEncode(changed)), password),
        throwsFormatException,
      );
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
