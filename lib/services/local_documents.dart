import 'package:flutter/services.dart';

class LocalDocuments {
  static const _channel = MethodChannel('com.algabri.pos/documents');
  static const maxBytes = 24 * 1024 * 1024;

  static Future<bool> save(String name, String mimeType, Uint8List data) async {
    if (data.length > maxBytes) {
      throw const FormatException('File exceeds the local export size limit.');
    }
    return await _channel.invokeMethod<bool>('save', {
          'name': name,
          'mime': mimeType,
          'data': data,
        }) ??
        false;
  }

  static Future<Uint8List?> open(String mimeType) =>
      _channel.invokeMethod<Uint8List>('open', {'mime': mimeType});
}
