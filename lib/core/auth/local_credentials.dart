import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:pointycastle/export.dart';

class LocalCredentials {
  static const iterations = 600000;
  static final _random = Random.secure();
  static const _channel = MethodChannel('com.algabri.pos/key-derivation');

  static String randomToken(int bytes) => List.generate(
    bytes,
    (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();

  static Future<String> hash(String secret, String salt) async {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      try {
        final key = await _channel.invokeMethod<Uint8List>('pbkdf2', {
          'secret': secret,
          'salt': salt,
          'iterations': iterations,
        });
        if (key != null && key.length == 32) return base64Encode(key);
      } on MissingPluginException {
        // A Dart-only test or an older Android platform uses the same KDF below.
      }
    }
    return compute(_derive, (secret, salt));
  }

  static bool matches(String actual, String expected) {
    if (actual.length != expected.length) return false;
    var difference = 0;
    for (var index = 0; index < actual.length; index++) {
      difference |= actual.codeUnitAt(index) ^ expected.codeUnitAt(index);
    }
    return difference == 0;
  }

  static String _derive((String, String) input) {
    final algorithm = PBKDF2KeyDerivator(HMac(SHA256Digest(), 64))
      ..init(
        Pbkdf2Parameters(
          Uint8List.fromList(utf8.encode(input.$2)),
          iterations,
          32,
        ),
      );
    return base64Encode(
      algorithm.process(Uint8List.fromList(utf8.encode(input.$1))),
    );
  }

  static void validatePassword(String password) {
    if (password.runes.length < 12 ||
        password.runes.length > 128 ||
        password.trim().isEmpty) {
      throw const FormatException('Use a password of 12 to 128 characters.');
    }
  }

  static void validatePin(String pin) {
    if (!RegExp(r'^[0-9]{6}$').hasMatch(pin) ||
        RegExp(r'^(\d)\1{5}$').hasMatch(pin) ||
        '01234567890123456789'.contains(pin) ||
        '98765432109876543210'.contains(pin)) {
      throw const FormatException(
        'Use six digits without repeated or sequential digits.',
      );
    }
  }
}
