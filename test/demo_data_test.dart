import 'dart:typed_data';

import 'package:algabri_pos/core/auth/local_session.dart';
import 'package:algabri_pos/core/models/product_model.dart';
import 'package:algabri_pos/data/local/database.dart';
import 'package:algabri_pos/data/repositories/auth_repository.dart';
import 'package:algabri_pos/data/repositories/business_repository.dart';
import 'package:algabri_pos/data/repositories/order_repository.dart';
import 'package:algabri_pos/data/repositories/product_repository.dart';
import 'package:algabri_pos/data/repositories/settings_repository.dart';
import 'package:algabri_pos/services/demo_data_service.dart';
import 'package:algabri_pos/services/product_image_service.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'seeds pharmacy demo once, deletes all demo data, and never re-seeds',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final session = LocalSession();
      final auth = AuthRepository(db, session);
      final settings = SettingsRepository(db, session);
      final products = ProductRepository(db, session);
      final orders = OrderRepository(db, session);
      final business = BusinessRepository(db, session);
      final demo = DemoDataService(
        db,
        session,
        settings,
        ProductImageService(),
      );

      await auth.createOwner(
        businessName: 'Al-Shifa Pharmacy',
        businessType: 'Pharmacy',
        businessAddress: 'Riyadh',
        currency: 'SAR',
        vatNumber: '',
        ownerName: 'Ahmed',
        password: 'owner-password-1234',
      );
      final identity = await auth.signInOwner('owner-password-1234');
      expect(identity, isNotNull);

      final seeded = await demo.seedIfNeeded(
        assetLoader: (_) async => Uint8List(0),
      );
      expect(seeded, isTrue);
      expect(await demo.isDemoActive(), isTrue);

      final allProducts = await products.getAll();
      expect(allProducts.length, 12);
      final allOrders = await orders.getAll();
      expect(allOrders.length, 5);
      final customers = await business.customers();
      expect(customers.length, 3);
      final expenses = await business.expenses();
      expect(expenses.length, 3);
      final suspended = await business.suspended();
      expect(suspended.length, 1);

      // Seeding again while active is a no-op
      expect(
        await demo.seedIfNeeded(assetLoader: (_) async => Uint8List(0)),
        isFalse,
      );

      // User adds a real product alongside demo data
      await products.createProduct(
        const Product(
          id: '',
          name: 'User Custom Item',
          price: 25,
          cost: 15,
          category: 'Pharmacy',
          stockQty: 10,
        ),
      );

      // Delete demo permanently
      await demo.clearDemoData();
      expect(await demo.isDemoActive(), isFalse);
      expect(
        await db.settingsDao.getValue(DemoDataService.stateKey),
        DemoDataService.stateDismissed,
      );

      // Demo records are gone, user product remains
      final remainingProducts = await products.getAll();
      expect(remainingProducts.length, 1);
      expect(remainingProducts.first.name, 'User Custom Item');
      expect((await orders.getAll()), isEmpty);
      expect((await business.customers()), isEmpty);
      expect((await business.expenses()), isEmpty);
      expect((await business.suspended()), isEmpty);

      // Must never re-seed even if catalog becomes empty
      await products.deleteProduct(remainingProducts.first.id);
      expect((await products.getAll()), isEmpty);
      expect(
        await demo.seedIfNeeded(assetLoader: (_) async => Uint8List(0)),
        isFalse,
      );
      expect((await products.getAll()), isEmpty);
    },
  );
}
