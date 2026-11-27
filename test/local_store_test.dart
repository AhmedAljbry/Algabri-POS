import 'dart:io';

import 'package:algabri_pos/core/auth/local_session.dart';
import 'package:algabri_pos/core/models/cart_item_model.dart';
import 'package:algabri_pos/core/models/product_model.dart';
import 'package:algabri_pos/data/local/database.dart';
import 'package:algabri_pos/data/repositories/auth_repository.dart';
import 'package:algabri_pos/data/repositories/business_repository.dart';
import 'package:algabri_pos/data/repositories/order_repository.dart';
import 'package:algabri_pos/data/repositories/product_repository.dart';
import 'package:algabri_pos/data/repositories/settings_repository.dart';
import 'package:algabri_pos/services/backup_service.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

const sample = Product(
  id: 'sku-1',
  name: 'Coffee',
  price: 10,
  cost: 4,
  category: 'Food',
  stockQty: 3,
  barcode: '1234567891234',
);
const ownerPassword = 'sample owner code for QA only';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'creates a local owner, persists lockout and rotates recovery',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      var date = DateTime(2026, 11, 26);
      final session = LocalSession(clock: () => date);
      final auth = AuthRepository(db, session, clock: () => date);
      const replacement = 'replacement owner password';
      expect(await auth.hasOwner(), false);
      final code = await auth.createOwner(
        businessName: 'Sample',
        businessType: 'Retail',
        businessAddress: '',
        ownerName: 'Owner',
        currency: 'SAR',
        vatNumber: '',
        password: ownerPassword,
      );
      expect(await auth.hasOwner(), true);
      for (var index = 0; index < 5; index++) {
        expect(await auth.signInOwner('incorrect'), isNull);
      }
      expect(await auth.signInOwner(ownerPassword), isNull);
      date = date.add(const Duration(minutes: 6));
      expect((await auth.signInOwner(ownerPassword))?.role, UserRole.owner);
      await auth.createCashier('Till A', '724613');
      session.end();
      expect(
        (await auth.signInCashier('Till A', '724613'))?.role,
        UserRole.cashier,
      );
      expect(() => session.requireOwner(), throwsStateError);
      date = date.add(const Duration(hours: 8));
      expect(session.requireUser, throwsStateError);
      final next = await auth.recoverOwner(code, replacement);
      expect(next, isNotNull);
      expect(next, isNot(code));
      expect(await auth.recoverOwner(code, 'different owner password'), isNull);
      expect((await auth.signInOwner(replacement))?.role, UserRole.owner);
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );

  test(
    'atomically posts sale, prevents duplicate or insufficient stock and records return',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final session = LocalSession()..start('owner', 'Owner', UserRole.owner);
      final products = ProductRepository(db, session);
      final orders = OrderRepository(db, session);
      final business = BusinessRepository(db, session);
      final settings = SettingsRepository(db, session);
      await settings.updateBusiness('Sample', 'Riyadh', '300000000000003');
      await products.createProduct(sample);
      await expectLater(
        products.createProduct(sample.copyWith(id: 'other')),
        throwsFormatException,
      );
      final cart = [const CartItem(product: sample, quantity: 2)];
      await expectLater(
        orders.createOrder(
          cartItems: cart,
          paymentMethod: 'cash',
          amountReceived: 19,
          requestId: 'underpaid',
        ),
        throwsFormatException,
      );
      expect((await products.getById(sample.id))?.stockQty, 3);
      session.start('cashier-a', 'Alice', UserRole.cashier);
      await expectLater(products.updateProduct(sample), throwsStateError);
      final sale = await orders.createOrder(
        cartItems: cart,
        paymentMethod: 'cash',
        amountReceived: 25,
        requestId: 'session-a-1',
      );
      expect(sale.invoiceNumber, endsWith('-001'));
      expect(sale.total, 23);
      expect(sale.changeAmount, 2);
      expect(sale.issuer?.name, 'Sample');
      expect((await products.getById(sample.id))?.stockQty, 1);
      final replay = await orders.createOrder(
        cartItems: cart,
        paymentMethod: 'cash',
        amountReceived: 25,
        requestId: 'session-a-1',
      );
      expect(replay.invoiceNumber, sale.invoiceNumber);
      await expectLater(
        orders.createOrder(
          cartItems: cart,
          paymentMethod: 'card_external',
          requestId: 'overstock',
        ),
        throwsStateError,
      );
      expect(() => business.refund(sale.id, 'Rejected'), throwsStateError);
      session.start('cashier-b', 'Alice', UserRole.cashier);
      expect(await orders.getById(sale.id), isNull);
      expect(await orders.getAll(), isEmpty);
      session.start('owner', 'Owner', UserRole.owner);
      await settings.updateBusiness('Later name', 'Riyadh', '300000000000003');
      expect((await orders.getById(sale.id))?.issuer?.name, 'Sample');
      expect(await business.refund(sale.id, 'Customer return'), 'RTN-002');
      expect((await products.getById(sample.id))?.stockQty, 3);
      await expectLater(
        business.adjustStock(sample.id, -4, restock: false),
        throwsStateError,
      );
      expect(
        (await business.stockMovements(sample.id)).map((row) => row.delta),
        [2, -2, 3],
      );
      final report = await business.report(
        DateTime(2025),
        DateTime(2030),
        'SAR',
      );
      expect(report.refunds, 2300);
      expect(report.grossCompleted, 2300);
      expect(report.revenue, 0);
      expect(report.grossProfit, 0);
    },
  );

  test(
    'migrates a v4 database preserving products and discarding pending cloud payloads',
    () async {
      final folder = await Directory.systemTemp.createTemp(
        'algabri-migration-',
      );
      addTearDown(() => folder.delete(recursive: true));
      final file = File('${folder.path}/old.db');
      final old = sqlite3.open(file.path);
      old.execute('''
      PRAGMA user_version = 4;
      CREATE TABLE products (
        id TEXT PRIMARY KEY, name TEXT NOT NULL, price REAL NOT NULL,
        category TEXT NOT NULL, stock_qty INTEGER NOT NULL DEFAULT 0, barcode TEXT,
        image_filename TEXT, image_url TEXT, is_deleted INTEGER NOT NULL DEFAULT 0,
        is_synced INTEGER NOT NULL DEFAULT 0, created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL
      );
      CREATE TABLE orders (
        id TEXT PRIMARY KEY, invoice_number TEXT NOT NULL, cashier_name TEXT NOT NULL,
        subtotal REAL NOT NULL, tax_amount REAL NOT NULL, total REAL NOT NULL, payment_method TEXT NOT NULL,
        amount_received REAL, change_amount REAL, previous_hash TEXT NOT NULL DEFAULT '0',
        is_synced INTEGER NOT NULL DEFAULT 0, created_at INTEGER NOT NULL
      );
      CREATE TABLE order_items (
        id TEXT PRIMARY KEY, order_id TEXT NOT NULL, product_id TEXT NOT NULL, product_name TEXT NOT NULL,
        product_price REAL NOT NULL, quantity INTEGER NOT NULL, subtotal REAL NOT NULL
      );
      CREATE TABLE cashier_profiles (id TEXT PRIMARY KEY, name TEXT NOT NULL,
        pin_hash TEXT NOT NULL, pin_salt TEXT NOT NULL, is_active INTEGER NOT NULL DEFAULT 1,
        created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL);
      CREATE TABLE app_settings (key TEXT PRIMARY KEY, value TEXT NOT NULL);
      CREATE TABLE sync_queue (id TEXT PRIMARY KEY, payload TEXT NOT NULL);
      INSERT INTO products (id,name,price,category,stock_qty,created_at,updated_at)
        VALUES ('a','Tea',4.25,'Other',10,0,0),('b','Tea',4.25,'Other',20,0,1);
      INSERT INTO orders (id,invoice_number,cashier_name,subtotal,tax_amount,total,payment_method,created_at)
        VALUES ('old-sale','LEGACY-001','Guest',10,1.5,11.5,'cash',1);
      INSERT INTO order_items VALUES ('line','old-sale','a','historical tea',5,2,10);
      INSERT INTO app_settings VALUES ('invoice_counter','15');
      INSERT INTO sync_queue VALUES ('credentials','legacy payload');
    ''');
      old.close();
      final db = AppDatabase(NativeDatabase(file));
      addTearDown(db.close);
      final items = await db.productDao.getAllActive();
      expect(items.map((row) => row.stockQty), unorderedEquals([10, 20]));
      expect((await db.orderDao.getById('old-sale'))?.total, 11.5);
      expect(
        (await db.orderDao.getItemsForOrder('old-sale')).single.productName,
        'historical tea',
      );
      expect(await db.settingsDao.getValue('invoice_counter'), '15');
      expect(
        await db
            .customSelect(
              "SELECT name FROM sqlite_master WHERE name='sync_queue'",
            )
            .get(),
        isEmpty,
      );
    },
  );

  test(
    'validates encrypted restore, retains local owner data and saves safety copy',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final folder = await Directory.systemTemp.createTemp('algabri-restore-');
      addTearDown(() => folder.delete(recursive: true));
      final session = LocalSession()..start('owner', 'Owner', UserRole.owner);
      final products = ProductRepository(db, session);
      final service = BackupService(
        db,
        session,
        rootDirectory: () async => folder,
      );
      const password = 'test-only backup passphrase';
      await db.settingsDao.setValue('owner_name', 'Original local owner');
      await products.createProduct(sample);
      final backup = await service.createBackup(password);
      await products.deleteProduct(sample.id);
      await expectLater(
        service.restore(backup, 'a wrong backup password'),
        throwsFormatException,
      );
      expect(await products.getById(sample.id), isNull);
      final safety = await service.restore(backup, password);
      expect(await safety.exists(), true);
      expect((await products.getById(sample.id))?.stockQty, 3);
      expect(
        await db.settingsDao.getValue('owner_name'),
        'Original local owner',
      );
      await service.restore(await safety.readAsBytes(), password);
      expect(await products.getById(sample.id), isNull);
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
