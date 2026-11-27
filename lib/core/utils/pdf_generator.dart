import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/order_model.dart';
import '../models/sale_totals.dart';
import 'zatca_tlv.dart';

class PdfGenerator {
  static Future<Uint8List> generate({
    required Order order,
    required String storeName,
    String storeAddress = '',
    String vatNumber = '',
    int width = 58,
    String language = 'en',
    String? refundReference,
  }) async {
    final issuer = order.issuer;
    final name = issuer?.name ?? storeName;
    final address = issuer?.address ?? storeAddress;
    final vat = issuer?.vatNumber ?? vatNumber;
    final currency = issuer?.currency ?? 'SAR';
    final validVat =
        currency == 'SAR' && RegExp(r'^3[0-9]{13}3$').hasMatch(vat);
    final arabic = language == 'ar' || validVat;
    String tr(String en, String ar) => language == 'ar'
        ? ar
        : validVat
        ? '$ar / $en'
        : en;
    final type = refundReference != null
        ? tr('Return record', 'سجل مرتجع')
        : validVat
        ? tr('Simplified tax invoice', 'فاتورة ضريبية مبسطة')
        : tr('Sales receipt', 'إيصال بيع');
    final regular = pw.Font.ttf(
      await rootBundle.load('assets/fonts/DejaVuSans.ttf'),
    );
    final bold = pw.Font.ttf(
      await rootBundle.load('assets/fonts/DejaVuSans-Bold.ttf'),
    );
    final pdf = pw.Document(
      title: '${refundReference ?? order.invoiceNumber} | Algabri POS',
      author: name,
      creator: 'Algabri POS',
    );
    String money(double amount) => '${amount.toStringAsFixed(2)} $currency';
    final logo = pw.MemoryImage(
      (await rootBundle.load('assets/branding/logo.png')).buffer.asUint8List(),
    );
    final qr = validVat && currency == 'SAR' && refundReference == null
        ? ZatcaTlv.toBase64(
            sellerName: name,
            vatNumber: vat,
            timestamp: order.createdAt.toUtc().toIso8601String(),
            total: order.total.toStringAsFixed(2),
            vatAmount: order.taxAmount.toStringAsFixed(2),
          )
        : null;
    final direction = arabic ? pw.TextDirection.rtl : pw.TextDirection.ltr;
    pw.Widget row(String label, String value, {bool rtlValue = false}) =>
        pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 2),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Expanded(child: pw.Text(label)),
              pw.SizedBox(width: 5),
              pw.Text(
                value,
                textDirection: rtlValue
                    ? pw.TextDirection.rtl
                    : pw.TextDirection.ltr,
              ),
            ],
          ),
        );
    pdf.addPage(
      pw.Page(
        pageTheme: pw.PageTheme(
          pageFormat: PdfPageFormat(
            (width == 80 ? 80 : 58) * PdfPageFormat.mm,
            double.infinity,
            marginAll: 4 * PdfPageFormat.mm,
          ),
          theme: pw.ThemeData.withFont(base: regular, bold: bold),
        ),
        build: (context) => pw.Directionality(
          textDirection: direction,
          child: pw.DefaultTextStyle(
            style: pw.TextStyle(font: regular, fontBold: bold, fontSize: 8),
            child: pw.Column(
              children: [
                pw.Image(logo, width: 28),
                pw.SizedBox(height: 5),
                pw.Text(
                  name,
                  style: pw.TextStyle(
                    fontSize: 12,
                    fontWeight: pw.FontWeight.bold,
                  ),
                  textAlign: pw.TextAlign.center,
                ),
                if (address.isNotEmpty)
                  pw.Text(address, textAlign: pw.TextAlign.center),
                if (vat.isNotEmpty) row(tr('VAT number', 'الرقم الضريبي'), vat),
                pw.SizedBox(height: 6),
                pw.Text(
                  type,
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                ),
                row(tr('Invoice', 'الفاتورة'), order.invoiceNumber),
                if (refundReference != null)
                  row(tr('Return', 'المرتجع'), refundReference),
                row(
                  tr('Date', 'التاريخ'),
                  DateFormat('yyyy-MM-dd HH:mm').format(order.createdAt),
                ),
                pw.Divider(),
                for (final item in order.items) ...[
                  row(
                    '${item.quantity} × ${item.productName}',
                    money(item.subtotal),
                  ),
                  row(tr('Unit price', 'سعر الوحدة'), money(item.productPrice)),
                  if (toMinor(item.productPrice) * item.quantity >
                      toMinor(item.subtotal))
                    row(
                      tr('Item discount', 'خصم الصنف'),
                      money(
                        fromMinor(
                          toMinor(item.productPrice) * item.quantity -
                              toMinor(item.subtotal),
                        ),
                      ),
                    ),
                ],
                pw.Divider(),
                if ((issuer?.discountMinor ?? 0) > 0)
                  row(
                    tr('Invoice discount', 'خصم الفاتورة'),
                    money(fromMinor(issuer!.discountMinor)),
                  ),
                row(tr('Subtotal', 'المجموع الفرعي'), money(order.subtotal)),
                row(tr('VAT', 'الضريبة'), money(order.taxAmount)),
                row(tr('Total', 'الإجمالي'), money(order.total)),
                row(
                  tr('Payment', 'الدفع'),
                  paymentLabel(order.paymentMethod, arabic: arabic),
                  rtlValue: arabic,
                ),
                if (order.amountReceived != null)
                  row(
                    tr('Cash received', 'المبلغ المستلم'),
                    money(order.amountReceived!),
                  ),
                if (order.changeAmount != null)
                  row(tr('Change', 'الباقي'), money(order.changeAmount!)),
                if (qr != null) ...[
                  pw.SizedBox(height: 7),
                  pw.BarcodeWidget(
                    barcode: pw.Barcode.qrCode(),
                    drawText: false,
                    data: qr,
                    width: 72,
                    height: 72,
                  ),
                ],
                pw.SizedBox(height: 8),
                pw.Text(tr('Algabri POS', 'الجبري لنقاط البيع')),
              ],
            ),
          ),
        ),
      ),
    );
    return pdf.save();
  }

  static String paymentLabel(String payment, {bool arabic = false}) =>
      switch (payment) {
        'cash' => arabic ? 'نقدي' : 'Cash',
        'card_external' => arabic ? 'بطاقة خارجية' : 'External card',
        'bank_transfer' => arabic ? 'تحويل بنكي' : 'Bank transfer',
        'card_simulated' => arabic ? 'محاكاة قديمة' : 'Legacy simulation',
        _ => payment,
      };
}
