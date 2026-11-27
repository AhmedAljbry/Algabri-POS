import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final localeProvider = StateProvider<Locale?>((ref) => null);
final themeModeProvider = StateProvider<ThemeMode>((ref) => ThemeMode.system);

extension AppLanguage on BuildContext {
  bool get isArabic => Localizations.localeOf(this).languageCode == 'ar';
  String tr(String english, String arabic) => isArabic ? arabic : english;
}

class AppearanceControls extends ConsumerWidget {
  const AppearanceControls({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(themeModeProvider);
    return Wrap(
      spacing: 8,
      alignment: WrapAlignment.center,
      children: [
        TextButton.icon(
          icon: const Icon(Icons.language),
          label: Text(context.tr('العربية', 'English')),
          onPressed: () => ref.read(localeProvider.notifier).state = Locale(
            context.isArabic ? 'en' : 'ar',
          ),
        ),
        IconButton(
          tooltip: context.tr('Switch appearance', 'تغيير المظهر'),
          icon: Icon(
            mode == ThemeMode.dark
                ? Icons.light_mode_outlined
                : Icons.dark_mode_outlined,
          ),
          onPressed: () => ref.read(themeModeProvider.notifier).state =
              Theme.of(context).brightness == Brightness.dark
              ? ThemeMode.light
              : ThemeMode.dark,
        ),
      ],
    );
  }
}
