import 'dart:convert';
import 'dart:typed_data';

/// ZATCA Phase 1 TLV QR encoder.
///
/// Generates a Base64-encoded TLV blob containing the five mandatory
/// ZATCA e-invoice tags suitable for embedding in a QR code.
class ZatcaTlv {
  const ZatcaTlv._();

  /// Encodes all five ZATCA TLV tags and returns the Base64 string
  /// to embed in the QR code widget or PDF.
  ///
  /// - [sellerName] — Arabic or English store name
  /// - [vatNumber]  — 15-digit VAT registration number (or empty string)
  /// - [timestamp]  — ISO-8601 date-time of the invoice (e.g. "2024-03-01T14:30:00Z")
  /// - [total]      — Total invoice amount including VAT, formatted as "123.45"
  /// - [vatAmount]  — VAT component only, formatted as "16.05"
  static String toBase64({
    required String sellerName,
    required String vatNumber,
    required String timestamp,
    required String total,
    required String vatAmount,
  }) {
    final bytes = _build([
      _tlv(1, sellerName),
      _tlv(2, vatNumber),
      _tlv(3, timestamp),
      _tlv(4, total),
      _tlv(5, vatAmount),
    ]);
    return base64Encode(bytes);
  }

  /// Encodes a single TLV entry: [tag] (1 byte) + length (1 byte) + UTF-8 [value].
  static Uint8List _tlv(int tag, String value) {
    final valueBytes = utf8.encode(value);
    final result = Uint8List(2 + valueBytes.length);
    result[0] = tag;
    result[1] = valueBytes.length;
    result.setRange(2, result.length, valueBytes);
    return result;
  }

  /// Concatenates all TLV entries into a single byte array.
  static Uint8List _build(List<Uint8List> entries) {
    final total = entries.fold<int>(0, (sum, e) => sum + e.length);
    final result = Uint8List(total);
    var offset = 0;
    for (final e in entries) {
      result.setRange(offset, offset + e.length, e);
      offset += e.length;
    }
    return result;
  }
}
