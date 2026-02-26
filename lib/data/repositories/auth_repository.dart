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
    final salt = PinHasher.generateSalt();
    final hash = PinHasher.hashPin(pin, salt);

    await _cashierDao.insertCashier(CashierProfilesCompanion.insert(
      id: const Uuid().v4(),
      name: name,
      pinHash: hash,
      pinSalt: salt,
      isActive: const Value(true),
      createdAt: DateTime.now().millisecondsSinceEpoch,
    ));
  }

  Future<List<CashierProfileRow>> getActiveCashiers() {
    return _cashierDao.getAllActive();
  }

  Future<void> deactivateCashier(String id) {
    return _cashierDao.deactivateCashier(id);
  }

  Future<bool> hasCashiers() async {
    final count = await _cashierDao.getActiveCount();
    return count > 0;
  }
}
