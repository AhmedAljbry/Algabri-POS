import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/appearance.dart';
import '../providers/checkout_provider.dart';

class SuccessScreen extends ConsumerWidget {
  const SuccessScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final order = ref.watch(checkoutProvider).createdOrder;
    final tr = context.tr;
    void back() {
      ref.read(checkoutProvider.notifier).reset();
      context.go('/pos');
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) back();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(tr('Sale complete', 'اكتمل البيع')),
          automaticallyImplyLeading: false,
        ),
        body: Center(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.all(24),
            children: [
              Icon(
                Icons.check_circle_outline,
                size: 64,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: 12),
              if (order != null) ...[
                Text(
                  order.invoiceNumber,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                Text(
                  '${order.total.toStringAsFixed(2)} ${order.issuer?.currency ?? 'SAR'}',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 18),
                OutlinedButton.icon(
                  onPressed: () {
                    ref.read(checkoutProvider.notifier).reset();
                    context.go('/orders/${order.id}');
                  },
                  icon: const Icon(Icons.receipt_long),
                  label: Text(tr('Open receipt', 'فتح الإيصال')),
                ),
              ],
              FilledButton(
                onPressed: back,
                child: Text(tr('New sale', 'بيع جديد')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
