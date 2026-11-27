import 'dart:convert';
import 'dart:typed_data';

import 'package:pointycastle/export.dart';

import '../core/auth/local_credentials.dart';
import 'local_documents.dart';

class BackupCodec {
  static const _format = 'algabri-pos-1';
  static const _maximumPayload = 17 * 1024 * 1024;

  static Future<Uint8List> seal(String payload, String password) async {
    LocalCredentials.validatePassword(password);
    final plaintext = Uint8List.fromList(utf8.encode(payload));
    if (plaintext.length > _maximumPayload) {
      throw const FormatException('Backup content exceeds the size limit.');
    }
    final salt = LocalCredentials.randomToken(16);
    final nonce = LocalCredentials.randomToken(12);
    final cipher = await _cipher(true, password, salt, nonce);
    final encrypted = cipher.process(plaintext);
    return Uint8List.fromList(
      utf8.encode(
        jsonEncode({
          'format': _format,
          'salt': salt,
          'nonce': nonce,
          'payload': base64Encode(encrypted),
        }),
      ),
    );
  }

  static Future<String> open(Uint8List bytes, String password) async {
    if (bytes.length > LocalDocuments.maxBytes) {
      throw const FormatException('Backup is too large.');
    }
    LocalCredentials.validatePassword(password);
    try {
      final box = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
      final salt = box['salt'] as String;
      final nonce = box['nonce'] as String;
      if (box['format'] != _format || !_isHex(salt, 32) || !_isHex(nonce, 24)) {
        throw const FormatException('Unsupported backup format.');
      }
      final cipher = await _cipher(false, password, salt, nonce);
      final decoded = cipher.process(base64Decode(box['payload'] as String));
      if (decoded.length > _maximumPayload) {
        throw const FormatException('Backup is too large.');
      }
      return utf8.decode(decoded);
    } on Object {
      throw const FormatException(
        'Backup is damaged, unsupported, or the password is incorrect.',
      );
    }
  }

  static bool _isHex(String value, int size) =>
      value.length == size && RegExp(r'^[0-9a-f]+$').hasMatch(value);

  static Future<GCMBlockCipher> _cipher(
    bool encrypt,
    String password,
    String salt,
    String nonce,
  ) async {
    final key = base64Decode(
      await LocalCredentials.hash(password, 'backup:$salt'),
    );
    final iv = Uint8List.fromList([
      for (var index = 0; index < nonce.length; index += 2)
        int.parse(nonce.substring(index, index + 2), radix: 16),
    ]);
    return GCMBlockCipher(AESEngine())..init(
      encrypt,
      AEADParameters(
        KeyParameter(key),
        128,
        iv,
        Uint8List.fromList(utf8.encode(_format)),
      ),
    );
  }
}
