import 'package:algabri_pos/app/app.dart';
import 'package:algabri_pos/app/app_startup.dart';
import 'package:algabri_pos/app/appearance.dart';
import 'package:algabri_pos/app/router.dart';
import 'package:algabri_pos/data/local/database.dart';
import 'package:algabri_pos/data/local/database_provider.dart';
import 'package:algabri_pos/features/auth/providers/auth_provider.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('owner creates and opens a fresh local workspace from the UI', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(520, 1080);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final database = AppDatabase(NativeDatabase.memory());
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(database),
        localeProvider.overrideWith((ref) => const Locale('en')),
      ],
    );
    addTearDown(database.close);
    addTearDown(container.dispose);
    await tester.runAsync(() async {
      await container.read(appStartupProvider.future);
      await container.read(ownerConfiguredProvider.future);
    });
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const AlgabriApp(),
      ),
    );
    await tester.pumpAndSettle();

    Future<void> enter(String label, String value) async {
      final field = find.byWidgetPredicate(
        (widget) =>
            widget is TextField && widget.decoration?.labelText == label,
      );
      expect(field, findsOneWidget);
      await tester.ensureVisible(field);
      await tester.enterText(field, value);
      await tester.pump();
    }

    Future<void> press(String label) async {
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      final button = find.widgetWithText(FilledButton, label);
      expect(button, findsOneWidget);
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pump();
    }

    Future<void> until(Finder target) async {
      for (var index = 0; index < 300 && target.evaluate().isEmpty; index++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 150)),
        );
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(target, findsOneWidget);
    }

    expect(find.text('Set up your business'), findsOneWidget);
    const password = 'one test password for local onboarding';
    await enter('Business name', 'UI fixture store');
    await enter('Owner name', 'Test owner');
    await enter('Password · at least 12 characters', password);
    await press('Create owner account');
    await until(find.text('Save your recovery code'));
    await press('I saved it');
    await until(find.text('Owner sign-in'));
    await enter('Password', password);
    await press('Sign in');
    await until(find.text('Net sales excluding VAT'));
    expect(container.read(authProvider).currentCashierName, 'Test owner');
    container.read(localeProvider.notifier).state = const Locale('ar');
    container.read(themeModeProvider.notifier).state = ThemeMode.dark;
    container.read(appRouterProvider).go('/pos');
    await tester.pumpAndSettle();
    final pos = find.text('نقاط البيع');
    expect(pos, findsOneWidget);
    final context = tester.element(pos);
    expect(Directionality.of(context), TextDirection.rtl);
    expect(Theme.of(context).brightness, Brightness.dark);
    tester.view.physicalSize = const Size(1120, 650);
    await tester.pumpAndSettle();
    expect(pos, findsOneWidget);
    expect(tester.takeException(), isNull);
  }, timeout: const Timeout(Duration(minutes: 3)));
}
