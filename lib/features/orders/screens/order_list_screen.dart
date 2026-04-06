import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../core/models/order_model.dart';
import '../../auth/providers/auth_provider.dart';
import '../providers/order_provider.dart';

class OrderListScreen extends ConsumerStatefulWidget {
  const OrderListScreen({super.key});

  @override
  ConsumerState<OrderListScreen> createState() => _OrderListScreenState();
}

class _OrderListScreenState extends ConsumerState<OrderListScreen>
    with SingleTickerProviderStateMixin {
  String _selectedFilter = 'All';
  String _searchQuery = '';
  final _searchController = TextEditingController();

  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeOut,
    );
    _fadeController.forward();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  List<Order> _filterOrders(List<Order> allOrders, AuthState authState) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    return allOrders.where((order) {
      // Cashier role filter
      if (authState.role == 'cashier' && order.cashierName != authState.currentCashierName) {
        return false;
      }

      // Date filter
      switch (_selectedFilter) {
        case 'Today':
          if (order.createdAt.isBefore(today)) return false;
        case 'This Week':
          final weekStart =
              today.subtract(Duration(days: today.weekday - 1));
          if (order.createdAt.isBefore(weekStart)) return false;
        case 'This Month':
          final monthStart = DateTime(now.year, now.month, 1);
          if (order.createdAt.isBefore(monthStart)) return false;
      }

      // Search filter
      if (_searchQuery.isNotEmpty) {
        final query = _searchQuery.toLowerCase();
        if (!order.invoiceNumber.toLowerCase().contains(query)) return false;
      }

      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final ordersAsync = ref.watch(ordersProvider);
    final authState = ref.watch(authProvider);

    return FadeTransition(
      opacity: _fadeAnimation,
      child: ordersAsync.when(
        data: (orders) {
          final filtered = _filterOrders(orders, authState);
          return Column(
            children: [
              // Header
              Container(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
                child: Row(
                  children: [
                    const Text(
                      'Order History',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: NexusTheme.textPrimary,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color:
                            NexusTheme.primaryBlue.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${filtered.length}',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: NexusTheme.primaryBlue,
                        ),
                      ),
                    ),
                    const Spacer(),
                    // Search
                    Container(
                      width: 240,
                      height: 42,
                      decoration: BoxDecoration(
                        color: NexusTheme.surfaceWhite,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: NexusTheme.textSecondary
                              .withValues(alpha: 0.1),
                        ),
                      ),
                      child: TextField(
                        controller: _searchController,
                        onChanged: (v) =>
                            setState(() => _searchQuery = v),
                        style: const TextStyle(
                            fontSize: 13, color: NexusTheme.textPrimary),
                        decoration: InputDecoration(
                          hintText: 'Search by invoice...',
                          hintStyle: TextStyle(
                            color: NexusTheme.textSecondary
                                .withValues(alpha: 0.4),
                            fontSize: 13,
                          ),
                          prefixIcon: Icon(
                            Icons.search_rounded,
                            size: 20,
                            color: NexusTheme.textSecondary
                                .withValues(alpha: 0.4),
                          ),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Filter chips
              Container(
                height: 48,
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Row(
                  children:
                      ['Today', 'This Week', 'This Month', 'All']
                          .map((filter) {
                    final isSelected = _selectedFilter == filter;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: GestureDetector(
                        onTap: () => setState(
                            () => _selectedFilter = filter),
                        child: AnimatedContainer(
                          duration:
                              const Duration(milliseconds: 250),
                          curve: Curves.easeOutCubic,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? NexusTheme.primaryBlue
                                : NexusTheme.surfaceWhite,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: isSelected
                                  ? NexusTheme.primaryBlue
                                  : NexusTheme.textSecondary
                                      .withValues(alpha: 0.12),
                            ),
                            boxShadow: isSelected
                                ? [
                                    BoxShadow(
                                      color: NexusTheme.primaryBlue
                                          .withValues(alpha: 0.25),
                                      blurRadius: 8,
                                      offset: const Offset(0, 2),
                                    ),
                                  ]
                                : null,
                          ),
                          child: Text(
                            filter,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: isSelected
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                              color: isSelected
                                  ? Colors.white
                                  : NexusTheme.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 8),

              // Orders list
              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.receipt_long_outlined,
                              size: 48,
                              color: NexusTheme.textSecondary
                                  .withValues(alpha: 0.3),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'No orders found',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: NexusTheme.textSecondary
                                    .withValues(alpha: 0.5),
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding:
                            const EdgeInsets.fromLTRB(24, 0, 24, 24),
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          final order = filtered[index];
                          return _OrderTile(
                            order: order,
                            index: index,
                            onTap: () =>
                                context.go('/orders/${order.id}'),
                          );
                        },
                      ),
              ),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Text('Error loading orders: $error'),
        ),
      ),
    );
  }
}

class _OrderTile extends StatefulWidget {
  final Order order;
  final int index;
  final VoidCallback onTap;

  const _OrderTile({
    required this.order,
    required this.index,
    required this.onTap,
  });

  @override
  State<_OrderTile> createState() => _OrderTileState();
}

class _OrderTileState extends State<_OrderTile>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    ));

    Future.delayed(Duration(milliseconds: widget.index * 50), () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _formatDate(DateTime date) {
    final months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    final hour = date.hour > 12 ? date.hour - 12 : date.hour;
    final amPm = date.hour >= 12 ? 'PM' : 'AM';
    return '${months[date.month - 1]} ${date.day}, ${date.year} '
        '${hour == 0 ? 12 : hour}:${date.minute.toString().padLeft(2, '0')} $amPm';
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.order;

    return FadeTransition(
      opacity: _fadeAnimation,
      child: SlideTransition(
        position: _slideAnimation,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Material(
            color: NexusTheme.surfaceWhite,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: widget.onTap,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color:
                        NexusTheme.textSecondary.withValues(alpha: 0.06),
                  ),
                ),
                child: Row(
                  children: [
                    // Sync icon
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: order.isSynced
                            ? NexusTheme.accentGreen
                                .withValues(alpha: 0.08)
                            : NexusTheme.warningAmber
                                .withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        order.isSynced
                            ? Icons.cloud_done_rounded
                            : Icons.cloud_upload_outlined,
                        size: 20,
                        color: order.isSynced
                            ? NexusTheme.accentGreen
                            : NexusTheme.warningAmber,
                      ),
                    ),
                    const SizedBox(width: 14),

                    // Invoice info
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            order.invoiceNumber,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: NexusTheme.textPrimary,
                              letterSpacing: -0.2,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${_formatDate(order.createdAt)}  •  ${order.cashierName}',
                            style: TextStyle(
                              fontSize: 12,
                              color: NexusTheme.textSecondary
                                  .withValues(alpha: 0.6),
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Total and payment method
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '${order.total.toStringAsFixed(2)} SAR',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: NexusTheme.textPrimary,
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: order.paymentMethod == 'cash'
                                ? NexusTheme.accentGreen
                                    .withValues(alpha: 0.08)
                                : NexusTheme.primaryBlue
                                    .withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            order.paymentMethod == 'cash'
                                ? 'Cash'
                                : 'Card',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: order.paymentMethod == 'cash'
                                  ? NexusTheme.accentGreen
                                  : NexusTheme.primaryBlue,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 20,
                      color: NexusTheme.textSecondary
                          .withValues(alpha: 0.3),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
