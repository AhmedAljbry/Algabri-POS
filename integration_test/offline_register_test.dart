import 'dart:convert';
import 'dart:io';

import 'package:algabri_pos/core/auth/local_credentials.dart';
import 'package:algabri_pos/core/auth/local_session.dart';
import 'package:algabri_pos/core/models/cart_item_model.dart';
import 'package:algabri_pos/core/models/product_model.dart';
import 'package:algabri_pos/core/utils/pdf_generator.dart';
import 'package:algabri_pos/data/local/database.dart';
import 'package:algabri_pos/data/repositories/auth_repository.dart';
import 'package:algabri_pos/data/repositories/business_repository.dart';
import 'package:algabri_pos/data/repositories/order_repository.dart';
import 'package:algabri_pos/data/repositories/product_repository.dart';
import 'package:algabri_pos/services/backup_service.dart';
import 'package:algabri_pos/shared/widgets/barcode_scanner_dialog.dart';
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

const testPassword = 'a local integration test password';
const backupPassword = 'offline integration backup password';
const barcode = '6901234567892';
const sampleProduct = Product(id: 'coffee-001', name: 'Test Coffee',
  price: 10, cost: 4, category: 'Food', stockQty: 6, barcode: barcode);

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Android offline workspace, sale, return, backup and reopen', (tester) async {
    await tester.runAsync(verifyOfflineRegister);
  }, timeout: const Timeout(Duration(minutes: 5)));
}

Future<void> verifyOfflineRegister() async {
  debugPrint('Starting Android native checks');
  const nativeKdf = MethodChannel('com.algabri.pos/key-derivation');
  final key = await nativeKdf.invokeMethod<Uint8List>('pbkdf2', {
    'secret': unicodeSecret, 'salt': 'algabri-compatibility-test',
    'iterations': LocalCredentials.iterations,
  });
  expect(key, isNotNull);
  expect(base64Encode(key!), expectedKey);
  expect(await LocalCredentials.hash(unicodeSecret, 'algabri-compatibility-test'), expectedKey);
  final decoded = await LocalBarcodeReader.decodeImage(base64Decode(barcodeFixture));
  expect(decoded, barcode);
  debugPrint('Android PBKDF2 and bundled ZXing verified');

  final dir = await Directory.systemTemp.createTemp('algabri-android-');
  final file = File('${dir.path}/register.sqlite');
  final session = LocalSession();
  final db = AppDatabase(NativeDatabase(file));
  final auth = AuthRepository(db, session);
  final products = ProductRepository(db, session);
  final orders = OrderRepository(db, session);
  final business = BusinessRepository(db, session);
  final backup = BackupService(db, session, rootDirectory: () async => dir);
  String? invoice;
  try {
    expect(await auth.hasOwner(), false);
    final recovery = await auth.createOwner(
      businessName: 'QA Local Shop', businessType: 'retail', businessAddress: 'Riyadh',
      ownerName: 'Test Owner', currency: 'SAR', vatNumber: '', password: testPassword,
    );
    expect(recovery.length, 39);
    expect((await auth.signInOwner(testPassword))?.role, UserRole.owner);
    debugPrint('First-launch local account setup and owner sign-in verified');

    await products.createProduct(sampleProduct);
    expect((await products.getByBarcode(decoded!))?.id, sampleProduct.id);
    final sale = await orders.createOrder(
      cartItems: const [CartItem(product: sampleProduct, quantity: 1)],
      paymentMethod: 'cash', requestId: 'offline-coffee-sale', amountReceived: 20,
    );
    invoice = sale.invoiceNumber;
    expect(sale.total, 10);
    expect(sale.changeAmount, 10);
    expect((await products.getByBarcode(barcode))?.stockQty, 5);
    final pdf = await PdfGenerator.generate(order: sale, storeName: 'Ignored for snapshotted sale', width: 80, language: 'ar');
    expect(utf8.decode(pdf.take(5).toList()), '%PDF-');
    debugPrint('Checkout, stock deduction and receipt generation verified');

    final saved = await backup.createBackup(backupPassword);
    await business.refund(sale.id, 'Customer returned the product');
    expect((await products.getByBarcode(barcode))?.stockQty, 6);
    final safety = await backup.restore(saved, backupPassword);
    expect(await safety.exists(), true);
    expect((await products.getByBarcode(barcode))?.stockQty, 5);
    expect(await business.refundReference(sale.id), isNull);
    debugPrint('Full return and encrypted restore verified');

    await auth.createCashier('Till 2', '724613');
    session.end();
    expect((await auth.signInCashier('Till 2', '724613'))?.role, UserRole.cashier);
    expect(await orders.getAll(), isEmpty);
    await expectLater(products.updateProduct(sampleProduct), throwsStateError);
    debugPrint('Cashier authentication and restrictions verified');
  } finally {
    session.end();
    await db.close();
  }
  final reopened = AppDatabase(NativeDatabase(file));
  try {
    final nextSession = LocalSession();
    final nextAuth = AuthRepository(reopened, nextSession);
    expect(await nextAuth.hasOwner(), true);
    expect((await nextAuth.signInOwner(testPassword))?.role, UserRole.owner);
    expect((await OrderRepository(reopened, nextSession).getAll()).single.invoiceNumber, invoice);
    expect((await ProductRepository(reopened, nextSession).getByBarcode(barcode))?.stockQty, 5);
    debugPrint('Workspace records and stock persisted after reopening SQLite');
  } finally {
    await reopened.close();
    await dir.delete(recursive: true);
  }
}

const unicodeSecret = 'كلمة مرور آمنة 🔐';
const expectedKey = 'SERnt0veyRd/iDOioIdwq7BXRTg91LLvCVANLu3Reh8=';
const barcodeFixture =
    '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';
