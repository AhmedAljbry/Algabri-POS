import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/appearance.dart';
import '../../data/local/database_provider.dart';
import '../../features/auth/providers/auth_provider.dart';
import '../../features/orders/providers/order_provider.dart';
import '../../features/pos/providers/cart_provider.dart';
import '../../features/pos/providers/product_provider.dart';

Future<bool> confirmAndClearDemoData(
  BuildContext context,
  WidgetRef ref,
) async {
  final tr = context.tr;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(tr('Delete demo data?', 'حذف بيانات المثال؟')),
      content: Text(
        tr(
          'Demo pharmacy products, sample orders, customers, and expenses will be permanently removed and will not appear again.',
          'سيتم حذف منتجات الصيدلية والطلبات والعملاء والمصروفات التجريبية نهائياً ولن تظهر مرة أخرى.',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(tr('Cancel', 'إلغاء')),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(tr('Delete permanently', 'حذف نهائياً')),
        ),
      ],
    ),
  );
  if (confirmed != true) return false;

  await ref.read(demoDataServiceProvider).clearDemoData();
  ref.read(cartProvider.notifier).clear();
  ref.read(activeDraftProvider.notifier).state = null;
  ref.invalidate(demoActiveProvider);
  ref.invalidate(categoriesProvider);
  ref.invalidate(productsProvider);
  ref.invalidate(ordersProvider);
  ref.invalidate(saleSettingsProvider);

  if (context.mounted) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(
            tr(
              'Demo data deleted permanently.',
              'تم حذف بيانات المثال نهائياً.',
            ),
          ),
        ),
      );
  }
  return true;
}

class DemoBanner extends ConsumerStatefulWidget {
  const DemoBanner({super.key});

  @override
  ConsumerState<DemoBanner> createState() => _DemoBannerState();
}

class _DemoBannerState extends ConsumerState<DemoBanner> {
  bool _busy = false;

  Future<void> _delete() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await confirmAndClearDemoData(context, ref);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isOwner = ref.watch(authProvider).role == 'owner';
    final active = ref.watch(demoActiveProvider).valueOrNull ?? false;
    if (!isOwner || !active) return const SizedBox.shrink();

    final tr = context.tr;
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: Material(
        color: colors.secondaryContainer,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: [
              Icon(
                Icons.local_pharmacy_outlined,
                color: colors.onSecondaryContainer,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  tr(
                    'Pharmacy demo data is active',
                    'بيانات مثال الصيدلية نشطة',
                  ),
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: colors.onSecondaryContainer,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.tonalIcon(
                onPressed: _busy ? null : _delete,
                icon: const Icon(Icons.delete_outline, size: 18),
                label: Text(tr('Delete Demo', 'حذف المثال')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
