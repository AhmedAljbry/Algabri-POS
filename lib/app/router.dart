import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/providers/auth_provider.dart';
import '../features/auth/screens/login_screen.dart';
import '../features/auth/screens/pin_screen.dart';
import '../features/business/screens/backup_screen.dart';
import '../features/business/screens/business_home.dart';
import '../features/business/screens/records_screen.dart';
import '../features/business/screens/report_screen.dart';
import '../features/checkout/screens/checkout_screen.dart';
import '../features/checkout/screens/success_screen.dart';
import '../features/orders/screens/order_detail_screen.dart';
import '../features/orders/screens/order_list_screen.dart';
import '../features/pos/screens/pos_screen.dart';
import '../features/products/screens/product_list_screen.dart';
import '../features/settings/screens/settings_screen.dart';
import 'shell_screen.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier(0);
  ref.listen(authProvider, (_, _) => refresh.value++);
  final router = GoRouter(
    initialLocation: '/login',
    refreshListenable: refresh,
    redirect: (context, state) {
      final auth = ref.read(authProvider);
      final path = state.uri.path;
      final isLogin = path == '/login' || path == '/pin';
      if (!auth.isAuthenticated) return isLogin ? null : '/login';
      if (isLogin) return auth.role == 'owner' ? '/dashboard' : '/pos';
      if (auth.role != 'owner' &&
          ['/products', '/dashboard', '/business'].any(path.startsWith)) {
        return '/pos';
      }
      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      GoRoute(path: '/pin', builder: (_, _) => const PinScreen()),
      GoRoute(path: '/checkout', builder: (_, _) => const CheckoutScreen()),
      GoRoute(
        path: '/checkout/success',
        builder: (_, _) => const SuccessScreen(),
      ),
      ShellRoute(
        builder: (_, _, child) => ShellScreen(child: child),
        routes: [
          GoRoute(
            path: '/dashboard',
            builder: (_, _) => const ReportScreen(dashboard: true),
          ),
          GoRoute(path: '/pos', builder: (_, _) => const PosScreen()),
          GoRoute(
            path: '/products',
            builder: (_, _) => const ProductListScreen(),
          ),
          GoRoute(
            path: '/orders',
            builder: (_, _) => const OrderListScreen(),
            routes: [
              GoRoute(
                path: ':id',
                builder: (_, state) =>
                    OrderDetailScreen(orderId: state.pathParameters['id']!),
              ),
            ],
          ),
          GoRoute(
            path: '/business',
            builder: (_, _) => const BusinessHome(),
            routes: [
              GoRoute(path: 'backup', builder: (_, _) => const BackupScreen()),
              GoRoute(path: 'reports', builder: (_, _) => const ReportScreen()),
              for (final section in [
                'categories',
                'customers',
                'expenses',
                'inventory',
              ])
                GoRoute(
                  path: section,
                  builder: (_, _) => RecordsScreen(section: section),
                ),
            ],
          ),
          GoRoute(path: '/settings', builder: (_, _) => const SettingsScreen()),
        ],
      ),
    ],
  );
  ref.onDispose(() {
    router.dispose();
    refresh.dispose();
  });
  return router;
});
