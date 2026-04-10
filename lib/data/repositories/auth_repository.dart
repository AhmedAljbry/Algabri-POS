import '../../core/utils/pin_hasher.dart';
import '../local/database.dart';
import '../local/daos/cashier_dao.dart';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

class AuthRepository {
  final CashierDao _cashierDao;

  AuthRepository(AppDatabase db) : _cashierDao = db.cashierDao;

  Future<bool> verifyPin(String name, String pin) async {
    final cashier = await _cashierDao.getByName(name);
    if (cashier == null) return false;
    return PinHasher.verifyPin(pin, cashier.pinSalt, cashier.pinHash);
  }

  Future<void> createCashier(String name, String pin) async {
    if (name.trim().isEmpty) throw Exception('Name cannot be empty');
    if (!RegExp(r'^\d{4}$').hasMatch(pin)) {
      throw Exception('PIN must be exactly 4 digits');
    }
    // Check for duplicate name (any state)
    final existing = await _cashierDao.getByNameAny(name.trim());
    if (existing != null) {
      throw Exception('A cashier with the name "$name" already exists');
    }

    final salt = PinHasher.generateSalt();
    final hash = PinHasher.hashPin(pin, salt);

    await _cashierDao.insertCashier(CashierProfilesCompanion.insert(
      id: const Uuid().v4(),
      name: name.trim(),
      pinHash: hash,
      pinSalt: salt,
      isActive: const Value(true),
      createdAt: DateTime.now().millisecondsSinceEpoch,
    ));
  }

  Future<List<CashierProfileRow>> getActiveCashiers() {
    return _cashierDao.getAllActive();
  }

  /// Returns ALL cashiers (active + inactive) for owner management view.
  Future<List<CashierProfileRow>> getAllCashiers() {
    return _cashierDao.getAllCashiers();
  }

  Future<void> deactivateCashier(String id) async {
    final activeCount = await _cashierDao.getActiveCount();
    if (activeCount <= 1) {
      throw Exception('Cannot deactivate the last active cashier');
    }
    return _cashierDao.deactivateCashier(id);
  }

  Future<void> reactivateCashier(String id) {
    return _cashierDao.reactivateCashier(id);
  }

  Future<void> updateCashierName(String id, String newName) async {
    if (newName.trim().isEmpty) throw Exception('Name cannot be empty');
    final existing = await _cashierDao.getByNameAny(newName.trim());
    if (existing != null && existing.id != id) {
      throw Exception('A cashier with the name "$newName" already exists');
    }
    return _cashierDao.updateName(id, newName.trim());
  }

  Future<void> resetCashierPin(String id, String newPin) async {
    if (!RegExp(r'^\d{4}$').hasMatch(newPin)) {
      throw Exception('PIN must be exactly 4 digits');
    }
    final salt = PinHasher.generateSalt();
    final hash = PinHasher.hashPin(newPin, salt);
    return _cashierDao.updatePin(id, hash, salt);
  }

  /// Change PIN for the currently logged-in cashier — verifies old PIN first.
  Future<void> changePinForCashier(
      String name, String oldPin, String newPin) async {
    if (!RegExp(r'^\d{4}$').hasMatch(newPin)) {
      throw Exception('New PIN must be exactly 4 digits');
    }
    final cashier = await _cashierDao.getByName(name);
    if (cashier == null) throw Exception('Cashier not found');
    final valid = PinHasher.verifyPin(oldPin, cashier.pinSalt, cashier.pinHash);
    if (!valid) throw Exception('Current PIN is incorrect');

    final salt = PinHasher.generateSalt();
    final hash = PinHasher.hashPin(newPin, salt);
    return _cashierDao.updatePin(cashier.id, hash, salt);
  }

  Future<bool> hasCashiers() async {
    final count = await _cashierDao.getActiveCount();
    return count > 0;
  }
}
