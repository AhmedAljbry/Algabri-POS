import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/providers/auth_provider.dart';
import 'theme.dart';

class ShellScreen extends ConsumerWidget {
  final Widget child;

  const ShellScreen({super.key, required this.child});

  static const _allRoutes = ['/pos', '/products', '/orders', '/dashboard', '/settings'];

  int _calculateSelectedIndex(String location) {
    if (location.startsWith('/pos')) return 0;
    if (location.startsWith('/products')) return 1;
    if (location.startsWith('/orders')) return 2;
    if (location.startsWith('/dashboard')) return 3;
    if (location.startsWith('/settings')) return 4;
    return 0;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final location = GoRouterState.of(context).uri.toString();
    final fullIndex = _calculateSelectedIndex(location);
    final authState = ref.watch(authProvider);
    final isCashier = authState.role == 'cashier';

    // Cashiers only see: POS (0), Orders (2), Settings (4)
    final visibleIndices = isCashier ? [0, 2, 4] : [0, 1, 2, 3, 4];
    final filteredIndex = visibleIndices.indexOf(fullIndex);
    final displayIndex = filteredIndex >= 0 ? filteredIndex : 0;

    return Scaffold(
      backgroundColor: NexusTheme.backgroundOffWhite,
      body: SafeArea(
        child: Row(
          children: [
            _NexusNavRail(
              selectedIndex: displayIndex,
              visibleIndices: visibleIndices,
              onDestinationSelected: (filteredIdx) {
                final routeIndex = visibleIndices[filteredIdx];
                context.go(_allRoutes[routeIndex]);
              },
              onLockPressed: () => context.go('/pin'),
            ),
            Expanded(child: child),
          ],
        ),
      ),
    );
  }
}

class _NexusNavRail extends StatelessWidget {
  final int selectedIndex;
  final List<int> visibleIndices;
  final ValueChanged<int> onDestinationSelected;
  final VoidCallback onLockPressed;

  const _NexusNavRail({
    required this.selectedIndex,
    required this.visibleIndices,
    required this.onDestinationSelected,
    required this.onLockPressed,
  });

  static const _allDestinations = [
    _NavItem(
      icon: Icons.point_of_sale_outlined,
      activeIcon: Icons.point_of_sale_rounded,
      label: 'POS',
    ),
    _NavItem(
      icon: Icons.inventory_2_outlined,
      activeIcon: Icons.inventory_2_rounded,
      label: 'Products',
    ),
    _NavItem(
      icon: Icons.receipt_long_outlined,
      activeIcon: Icons.receipt_long_rounded,
      label: 'Orders',
    ),
    _NavItem(
      icon: Icons.dashboard_outlined,
      activeIcon: Icons.dashboard_rounded,
      label: 'Dashboard',
    ),
    _NavItem(
      icon: Icons.settings_outlined,
      activeIcon: Icons.settings_rounded,
      label: 'Settings',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final destinations = visibleIndices.map((i) => _allDestinations[i]).toList();

    // Glassmorphism properties
    final borderColor = Colors.white.withAlpha(80);
    final shadowColor = NexusTheme.primaryBlue.withAlpha(25);
    const glassColor = NexusTheme.backgroundOffWhite;

    return Container(
      width: 96,
      margin: const EdgeInsets.fromLTRB(16, 16, 8, 16),
      decoration: BoxDecoration(
        color: glassColor,
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: borderColor, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: shadowColor,
            blurRadius: 40,
            offset: const Offset(8, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Column(
            children: [
              // Stylish Logo
              Container(
                width: 52,
                height: 52,
                margin: const EdgeInsets.only(top: 24, bottom: 32),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [NexusTheme.primaryBlue, Color(0xFF3B82F6)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: NexusTheme.primaryBlue.withAlpha(80),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Center(
                  child: Text(
                    'N',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),

              // Nav items area
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Stack(
                    children: [
                      // Animated Indicator
                      AnimatedPositioned(
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeOutCubic,
                        top: selectedIndex * 76.0,
                        left: 0,
                        right: 0,
                        height: 76,
                        child: Center(
                          child: Container(
                            height: 64,
                            decoration: BoxDecoration(
                              color: NexusTheme.primaryBlue.withAlpha(25),
                              borderRadius: BorderRadius.circular(20),
                            ),
                          ),
                        ),
                      ),
                      // Buttons
                      Column(
                        children: List.generate(
                          destinations.length,
                          (i) => SizedBox(
                            height: 76,
                            child: _NavButton(
                              item: destinations[i],
                              isSelected: selectedIndex == i,
                              onTap: () => onDestinationSelected(i),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Divider
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Divider(
                  height: 1,
                  color: NexusTheme.textSecondary.withAlpha(30),
                ),
              ),

              // Lock button
              Padding(
                padding: const EdgeInsets.only(top: 12, bottom: 24),
                child: _NavButton(
                  item: const _NavItem(
                    icon: Icons.lock_outline_rounded,
                    activeIcon: Icons.lock_rounded,
                    label: 'Lock',
                  ),
                  isSelected: false,
                  onTap: onLockPressed,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  final _NavItem item;
  final bool isSelected;
  final VoidCallback onTap;

  const _NavButton({
    required this.item,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        height: 64,
        width: double.infinity,
        color: Colors.transparent,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Icon transition
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              transitionBuilder: (child, animation) => ScaleTransition(
                scale: animation,
                child: child,
              ),
              child: Icon(
                isSelected ? item.activeIcon : item.icon,
                key: ValueKey(isSelected),
                color: isSelected
                    ? NexusTheme.primaryBlue
                    : NexusTheme.textSecondary,
                size: 26,
              ),
            ),
            const SizedBox(height: 4),
            // Text transition
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 250),
              style: TextStyle(
                color: isSelected
                    ? NexusTheme.primaryBlue
                    : NexusTheme.textSecondary,
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              ),
              child: Text(item.label),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;

  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });
}
