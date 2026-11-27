import 'dart:convert';

import 'package:uuid/uuid.dart';

import '../../core/auth/local_credentials.dart';
import '../../core/auth/local_session.dart';
import '../local/database.dart';

class AuthRepository {
  AuthRepository(this._db, this._session, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final AppDatabase _db;
  final LocalSession _session;
  final DateTime Function() _clock;
  static const _ownerId = 'owner';
  static const _pinPrefix = 'pbkdf2:v1:';
  static const _attemptsAllowed = 5;
  static const _lockDuration = Duration(minutes: 5);

  Future<bool> hasOwner() async => await _get('owner_hash') != null;

  Future<String> createOwner({
    required String businessName,
    required String businessType,
    required String businessAddress,
    required String ownerName,
    required String currency,
    required String vatNumber,
    required String password,
  }) async {
    LocalCredentials.validatePassword(password);
    if (businessName.trim().isEmpty ||
        utf8.encode(businessName.trim()).length > 255 ||
        businessAddress.trim().length > 300 ||
        ownerName.trim().length > 80 ||
        ownerName.trim().isEmpty ||
        businessType.trim().isEmpty ||
        !RegExp(r'^[A-Z]{3}$').hasMatch(currency) ||
        (vatNumber.isNotEmpty &&
            !RegExp(r'^3[0-9]{13}3$').hasMatch(vatNumber))) {
      throw const FormatException('Check the business details and VAT number.');
    }
    final salt = LocalCredentials.randomToken(16);
    final hash = await LocalCredentials.hash(password, salt);
    final recovery = await _newRecovery();
    await _db.transaction(() async {
      if (await hasOwner()) {
        throw StateError('An owner already exists on this device.');
      }
      final settings = {
        'owner_name': ownerName.trim(),
        'owner_salt': salt,
        'owner_hash': hash,
        'owner_recovery_salt': recovery.salt,
        'owner_recovery_hash': recovery.hash,
        'store_name': businessName.trim(),
        'store_type': businessType.trim(),
        'store_address': businessAddress.trim(),
        'currency': currency,
        'vat_number': vatNumber,
        'tax_bps': vatNumber.isEmpty ? '0' : '1500',
      };
      for (final setting in settings.entries) {
        await _set(setting.key, setting.value);
      }
      await _db.audit(
        _ownerId,
        'owner.create',
        _ownerId,
        _clock().millisecondsSinceEpoch,
      );
    });
    return recovery.code;
  }

  Future<LocalIdentity?> signInOwner(String password) async {
    final name = await _db.transaction(() async {
      final accepted = await _verify(
        'owner_login',
        password,
        await _get('owner_salt'),
        await _get('owner_hash'),
      );
      return accepted ? await _get('owner_name') : null;
    });
    return name == null ? null : _session.start(_ownerId, name, UserRole.owner);
  }

  Future<LocalIdentity?> signInCashier(String name, String pin) async {
    final row = await _db.transaction(() async {
      final cashier = await _db.cashierDao.getByName(name);
      final encoded = cashier?.pinHash ?? '';
      final accepted = await _verify(
        'cashier_login',
        pin,
        cashier?.pinSalt,
        encoded.startsWith(_pinPrefix)
            ? encoded.substring(_pinPrefix.length)
            : null,
      );
      return accepted ? cashier : null;
    });
    return row == null
        ? null
        : _session.start(row.id, row.name, UserRole.cashier);
  }

  Future<void> changeOwnerPassword(String current, String replacement) async {
    _session.requireOwner();
    LocalCredentials.validatePassword(replacement);
    final changed = await _db.transaction(() async {
      if (!await _verify(
        'owner_login',
        current,
        await _get('owner_salt'),
        await _get('owner_hash'),
      )) {
        return false;
      }
      await _savePassword(replacement);
      return true;
    });
    if (!changed) throw StateError('Incorrect password or temporarily locked.');
  }

  Future<String?> recoverOwner(String code, String replacement) async {
    LocalCredentials.validatePassword(replacement);
    final normalized = code.toLowerCase().replaceAll(RegExp(r'[\s-]'), '');
    return _db.transaction(() async {
      if (!await _verify(
        'owner_recovery',
        normalized,
        await _get('owner_recovery_salt'),
        await _get('owner_recovery_hash'),
      )) {
        return null;
      }
      await _savePassword(replacement);
      final recovery = await _newRecovery();
      await _set('owner_recovery_salt', recovery.salt);
      await _set('owner_recovery_hash', recovery.hash);
      await _set('owner_login_attempts', '0');
      await _set('owner_login_until', '0');
      await _db.audit(
        _ownerId,
        'owner.recover',
        _ownerId,
        _clock().millisecondsSinceEpoch,
      );
      return recovery.code;
    });
  }

  Future<List<String>> getActiveCashiers() async {
    final rows = await _db.cashierDao.getAllActive();
    return [
      for (final row in rows)
        if (row.pinHash.startsWith(_pinPrefix)) row.name,
    ];
  }

  Future<List<CashierProfileRow>> getAllCashiers() {
    _session.requireOwner();
    return _db.cashierDao.getAllCashiers();
  }

  Future<void> createCashier(String name, String pin) async {
    _session.requireOwner();
    final cleanName = _validateName(name);
    final credential = await _newPin(pin);
    await _db.transaction(() async {
      _session.requireOwner();
      if (await _db.cashierDao.getByNameAny(cleanName) != null) {
        throw StateError('This cashier name is already in use.');
      }
      final now = _clock().millisecondsSinceEpoch;
      await _db.cashierDao.insertCashier(
        CashierProfilesCompanion.insert(
          id: const Uuid().v4(),
          name: cleanName,
          pinHash: credential.hash,
          pinSalt: credential.salt,
          createdAt: now,
          updatedAt: now,
        ),
      );
    });
  }

  Future<void> deactivateCashier(String id) {
    _session.requireOwner();
    return _db.cashierDao.deactivateCashier(id);
  }

  Future<void> reactivateCashier(String id) {
    _session.requireOwner();
    return _db.cashierDao.reactivateCashier(id);
  }

  Future<void> updateCashierName(String id, String newName) {
    _session.requireOwner();
    final cleanName = _validateName(newName);
    return _db.transaction(() async {
      final existing = await _db.cashierDao.getByNameAny(cleanName);
      if (existing != null && existing.id != id) {
        throw StateError('This cashier name is already in use.');
      }
      await _db.cashierDao.updateName(id, cleanName);
    });
  }

  Future<void> resetCashierPin(String id, String newPin) async {
    _session.requireOwner();
    final credential = await _newPin(newPin);
    _session.requireOwner();
    await _db.cashierDao.updatePin(id, credential.hash, credential.salt);
  }

  Future<void> changePinForCashier(
    String name,
    String oldPin,
    String newPin,
  ) async {
    final identity = _session.requireUser();
    if (identity.role != UserRole.cashier || identity.name != name) {
      throw StateError('Sign in as this cashier to change the PIN.');
    }
    final replacement = await _newPin(newPin);
    final changed = await _db.transaction(() async {
      final row = await _db.cashierDao.getById(identity.id);
      final oldHash = row?.pinHash ?? '';
      if (!await _verify(
        'cashier_login',
        oldPin,
        row?.pinSalt,
        oldHash.startsWith(_pinPrefix)
            ? oldHash.substring(_pinPrefix.length)
            : null,
      )) {
        return false;
      }
      await _db.cashierDao.updatePin(
        identity.id,
        replacement.hash,
        replacement.salt,
      );
      return true;
    });
    if (!changed) throw StateError('Incorrect PIN or temporarily locked.');
  }

  Future<bool> _verify(
    String key,
    String input,
    String? salt,
    String? hash,
  ) async {
    final now = _clock().millisecondsSinceEpoch;
    final until = int.tryParse(await _get('${key}_until') ?? '') ?? 0;
    if (until > now) return false;
    var failures = until > 0
        ? 0
        : int.tryParse(await _get('${key}_attempts') ?? '') ?? 0;
    final accepted =
        input.length <= 256 &&
        hash != null &&
        salt != null &&
        LocalCredentials.matches(
          await LocalCredentials.hash(input, salt),
          hash,
        );
    failures = accepted ? 0 : failures + 1;
    await _set('${key}_attempts', '$failures');
    await _set(
      '${key}_until',
      failures >= _attemptsAllowed
          ? '${now + _lockDuration.inMilliseconds}'
          : '0',
    );
    return accepted;
  }

  Future<void> _savePassword(String password) async {
    final salt = LocalCredentials.randomToken(16);
    await _set('owner_salt', salt);
    await _set('owner_hash', await LocalCredentials.hash(password, salt));
  }

  Future<({String salt, String hash, String code})> _newRecovery() async {
    final token = LocalCredentials.randomToken(16);
    final salt = LocalCredentials.randomToken(16);
    final hash = await LocalCredentials.hash(token, salt);
    final code = RegExp(
      r'.{4}',
    ).allMatches(token).map((part) => part.group(0)).join('-');
    return (salt: salt, hash: hash, code: code);
  }

  Future<({String salt, String hash})> _newPin(String pin) async {
    LocalCredentials.validatePin(pin);
    final salt = LocalCredentials.randomToken(16);
    return (
      salt: salt,
      hash: '$_pinPrefix${await LocalCredentials.hash(pin, salt)}',
    );
  }

  String _validateName(String name) {
    final value = name.trim();
    if (value.isEmpty || value.length > 80) {
      throw const FormatException('Enter a valid name.');
    }
    return value;
  }

  Future<String?> _get(String key) => _db.settingsDao.getValue(key);
  Future<void> _set(String key, String value) =>
      _db.settingsDao.setValue(key, value);
}
