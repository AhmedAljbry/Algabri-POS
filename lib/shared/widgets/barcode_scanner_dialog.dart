import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/appearance.dart';

class LocalBarcodeReader {
  static const _channel = MethodChannel('com.algabri.pos/barcode');

  static Future<String?> scan(String prompt) =>
      _channel.invokeMethod<String>('scan', prompt);

  static Future<String?> decodeImage(Uint8List bytes) =>
      _channel.invokeMethod<String>('decode', bytes);
}

Future<String?> showBarcodeScannerDialog(BuildContext context) async {
  final tr = context.tr;
  try {
    return await LocalBarcodeReader.scan(
      tr('Point the camera at a barcode', 'وجّه الكاميرا إلى الباركود'),
    );
  } on PlatformException {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr(
              'Camera unavailable. Enter the barcode manually.',
              'الكاميرا غير متاحة. أدخل الباركود يدويًا.',
            ),
          ),
        ),
      );
    }
    return null;
  }
}
