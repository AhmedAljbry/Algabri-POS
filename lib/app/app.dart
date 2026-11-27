import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/business/providers/backup_provider.dart';
import 'app_startup.dart';
import 'appearance.dart';
import 'router.dart';
import 'theme.dart';

class AlgabriApp extends ConsumerWidget {
  const AlgabriApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(backupSchedulerProvider);
    final startup = ref.watch(appStartupProvider);
    final router = ref.watch(appRouterProvider);
    return MaterialApp.router(
      onGenerateTitle: (context) =>
          context.tr('Algabri POS', 'الجبري لنقاط البيع'),
      theme: AlgabriTheme.themeData,
      darkTheme: AlgabriTheme.darkTheme,
      themeMode: ref.watch(themeModeProvider),
      locale: ref.watch(localeProvider),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      routerConfig: router,
      debugShowCheckedModeBanner: false,
      builder: (context, child) => startup.when(
        data: (_) => child ?? const SizedBox.shrink(),
        loading: () =>
            const Scaffold(body: Center(child: CircularProgressIndicator())),
        error: (_, _) => Scaffold(
          body: Center(
            child: FilledButton(
              onPressed: () => ref.invalidate(appStartupProvider),
              child: Text(
                context.tr(
                  'Storage could not be opened. Retry',
                  'تعذّر فتح مساحة التخزين. أعد المحاولة',
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
