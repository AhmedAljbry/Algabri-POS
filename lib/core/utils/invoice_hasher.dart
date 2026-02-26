import 'dart:convert';

import 'package:crypto/crypto.dart';

class InvoiceHasher {
  static String computeHash(
    String invoiceNumber,
    double total,
    int timestampMs,
  ) {
    final data = '$invoiceNumber|$total|$timestampMs';
    final bytes = utf8.encode(data);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  static const String genesisHash = '0';
}
