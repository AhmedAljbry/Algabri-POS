import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/providers/auth_provider.dart';
import 'appearance.dart';

class ShellScreen extends ConsumerWidget {
  const ShellScreen({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final tr = context.tr;
    final destinations = [
      if (auth.role == 'owner')
        ('/dashboard', Icons.dashboard_outlined, tr('Dashboard', 'الرئيسية')),
      ('/pos', Icons.point_of_sale, tr('Register', 'البيع')),
      if (auth.role == 'owner')
        ('/products', Icons.inventory_2_outlined, tr('Products', 'المنتجات')),
      ('/orders', Icons.receipt_long_outlined, tr('Sales', 'المبيعات')),
      if (auth.role == 'owner')
        ('/business', Icons.apps, tr('Business', 'النشاط')),
      ('/settings', Icons.settings_outlined, tr('Settings', 'الإعدادات')),
    ];
    final path = GoRouterState.of(context).uri.path;
    final index = destinations.indexWhere((item) => path.startsWith(item.$1));
    void open(int index) => context.go(destinations[index].$1);
    final window = MediaQuery.sizeOf(context);
    final wide = window.width >= 820 && window.height >= 500;
    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: wide
          ? SafeArea(
              child: Row(
                children: [
                  NavigationRail(
                    selectedIndex: index < 0 ? null : index,
                    labelType: NavigationRailLabelType.all,
                    leading: Image.asset(
                      'assets/branding/logo.png',
                      width: 44,
                      height: 44,
                    ),
                    onDestinationSelected: open,
                    destinations: [
                      for (final destination in destinations)
                        NavigationRailDestination(
                          icon: Icon(destination.$2),
                          label: Text(destination.$3),
                        ),
                    ],
                  ),
                  const VerticalDivider(width: 1),
                  Expanded(child: child),
                ],
              ),
            )
          : child,
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              height: 64,
              labelBehavior:
                  NavigationDestinationLabelBehavior.onlyShowSelected,
              selectedIndex: index < 0 ? 0 : index,
              onDestinationSelected: open,
              destinations: [
                for (final destination in destinations)
                  NavigationDestination(
                    icon: Icon(destination.$2),
                    label: destination.$3,
                  ),
              ],
            ),
    );
  }
}
