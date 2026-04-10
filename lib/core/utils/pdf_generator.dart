import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:qr_flutter/qr_flutter.dart';
import 'dart:ui' as ui;

import '../models/order_model.dart';
import './zatca_tlv.dart';

/// Generates an in-memory PDF receipt in 58mm thermal style.
class PdfGenerator {
  const PdfGenerator._();

  /// Builds a PDF receipt for [order] using the given store settings.
  ///
  /// - [storeName]    — from settings (required)
  /// - [storeAddress] — from settings (optional; omitted if empty)
  /// - [vatNumber]    — from settings (optional; shown if non-empty)
  ///
  /// Returns raw PDF bytes ready for [Printing.sharePdf].
  static Future<Uint8List> generate({
    required Order order,
    required String storeName,
    String storeAddress = '',
    String vatNumber = '',
  }) async {
    final pdf = pw.Document();

    // Format helpers
    final currencyFmt = NumberFormat('#,##0.00', 'en_US');
    final dateFmt = DateFormat('dd/MM/yyyy HH:mm');
    final dateStr = dateFmt.format(order.createdAt.toLocal());
    final vatPct = (order.taxAmount / order.subtotal * 100)
        .clamp(0, 100)
        .toStringAsFixed(0);

    // ZATCA QR payload
    final qrData = ZatcaTlv.toBase64(
      sellerName: storeName,
      vatNumber: vatNumber,
      timestamp: order.createdAt.toUtc().toIso8601String(),
      total: order.total.toStringAsFixed(2),
      vatAmount: order.taxAmount.toStringAsFixed(2),
    );

    // Render QR to image bytes for PDF embedding
    final qrImageBytes = await _renderQrToBytes(qrData);

    final pw.MemoryImage? qrImage =
        qrImageBytes != null ? pw.MemoryImage(qrImageBytes) : null;

    pdf.addPage(
      pw.Page(
        pageTheme: pw.PageTheme(
          pageFormat: PdfPageFormat(
            58 * PdfPageFormat.mm,
            double.infinity,
            marginAll: 4 * PdfPageFormat.mm,
          ),
        ),
        build: (ctx) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.center,
          children: [
            // Store header
            pw.Text(
              storeName,
              style: pw.TextStyle(
                fontSize: 11,
                fontWeight: pw.FontWeight.bold,
              ),
              textAlign: pw.TextAlign.center,
            ),
            if (storeAddress.isNotEmpty) ...[
              pw.SizedBox(height: 2),
              pw.Text(
                storeAddress,
                style: const pw.TextStyle(fontSize: 8),
                textAlign: pw.TextAlign.center,
              ),
            ],
            if (vatNumber.isNotEmpty) ...[
              pw.SizedBox(height: 2),
              pw.Text(
                'VAT: $vatNumber',
                style: const pw.TextStyle(fontSize: 8),
                textAlign: pw.TextAlign.center,
              ),
            ],

            pw.SizedBox(height: 6),
            _divider(),

            // Invoice metadata
            _row('Invoice', order.invoiceNumber, fontSize: 8),
            _row('Date', dateStr, fontSize: 8),
            _row('Cashier', order.cashierName, fontSize: 8),
            _row('Payment',
                order.paymentMethod == 'cash' ? 'Cash' : 'Card (Simulated)',
                fontSize: 8),

            _divider(),

            // Line items header
            pw.Row(
              children: [
                pw.Expanded(
                    flex: 5,
                    child: pw.Text('Item',
                        style: pw.TextStyle(
                            fontSize: 8, fontWeight: pw.FontWeight.bold))),
                pw.SizedBox(width: 4),
                pw.Text('Qty',
                    style: pw.TextStyle(
                        fontSize: 8, fontWeight: pw.FontWeight.bold)),
                pw.SizedBox(width: 4),
                pw.Expanded(
                  flex: 3,
                  child: pw.Text('Total',
                      textAlign: pw.TextAlign.right,
                      style: pw.TextStyle(
                          fontSize: 8, fontWeight: pw.FontWeight.bold)),
                ),
              ],
            ),
            _thinDivider(),

            // Line items
            ...order.items.map((item) => pw.Padding(
                  padding: const pw.EdgeInsets.symmetric(vertical: 1),
                  child: pw.Row(
                    children: [
                      pw.Expanded(
                        flex: 5,
                        child: pw.Text(item.productName,
                            style: const pw.TextStyle(fontSize: 8)),
                      ),
                      pw.SizedBox(width: 4),
                      pw.Text('${item.quantity}',
                          style: const pw.TextStyle(fontSize: 8)),
                      pw.SizedBox(width: 4),
                      pw.Expanded(
                        flex: 3,
                        child: pw.Text(
                            'SAR ${currencyFmt.format(item.subtotal)}',
                            textAlign: pw.TextAlign.right,
                            style: const pw.TextStyle(fontSize: 8)),
                      ),
                    ],
                  ),
                )),

            _divider(),

            // Totals
            _row('Subtotal', 'SAR ${currencyFmt.format(order.subtotal)}',
                fontSize: 8),
            _row('VAT ($vatPct%)', 'SAR ${currencyFmt.format(order.taxAmount)}',
                fontSize: 8),
            pw.SizedBox(height: 2),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('TOTAL',
                    style: pw.TextStyle(
                        fontSize: 10, fontWeight: pw.FontWeight.bold)),
                pw.Text('SAR ${currencyFmt.format(order.total)}',
                    style: pw.TextStyle(
                        fontSize: 10, fontWeight: pw.FontWeight.bold)),
              ],
            ),

            if (order.amountReceived != null) ...[
              pw.SizedBox(height: 2),
              _row('Cash Received',
                  'SAR ${currencyFmt.format(order.amountReceived!)}',
                  fontSize: 8),
              _row('Change',
                  'SAR ${currencyFmt.format(order.changeAmount ?? 0)}',
                  fontSize: 8),
            ],

            _divider(),

            // ZATCA QR
            if (qrImage != null) ...[
              pw.SizedBox(height: 4),
              pw.Center(
                child: pw.Text('ZATCA QR',
                    style: const pw.TextStyle(fontSize: 7)),
              ),
              pw.SizedBox(height: 4),
              pw.Center(
                child: pw.Image(qrImage, width: 80, height: 80),
              ),
              pw.SizedBox(height: 4),
            ],

            _divider(),

            pw.SizedBox(height: 4),
            pw.Center(
              child: pw.Text('Thank you!',
                  style: pw.TextStyle(
                      fontSize: 9, fontStyle: pw.FontStyle.italic)),
            ),
            pw.SizedBox(height: 2),
            pw.Center(
              child: pw.Text('Powered by Nexus POS',
                  style: const pw.TextStyle(fontSize: 7)),
            ),
          ],
        ),
      ),
    );

    return pdf.save();
  }

  static pw.Widget _divider() => pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 3),
        child: pw.Divider(height: 1, thickness: 0.5),
      );

  static pw.Widget _thinDivider() => pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 2),
        child: pw.Divider(height: 0.5, thickness: 0.3),
      );

  static pw.Widget _row(String label, String value,
      {double fontSize = 9}) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(label, style: pw.TextStyle(fontSize: fontSize)),
        pw.Text(value, style: pw.TextStyle(fontSize: fontSize)),
      ],
    );
  }

  /// Renders a QR barcode to raw PNG bytes via dart:ui for embedding in PDF.
  static Future<Uint8List?> _renderQrToBytes(String data) async {
    try {
      final qrPainter = QrPainter(
        data: data,
        version: QrVersions.auto,
        errorCorrectionLevel: QrErrorCorrectLevel.M,
        color: const ui.Color(0xFF000000),
      );
      const size = 200.0;
      final image = await qrPainter.toImage(size);
      final byteData =
          await image.toByteData(format: ui.ImageByteFormat.png);
      return byteData?.buffer.asUint8List();
    } catch (_) {
      return null;
    }
  }
}
