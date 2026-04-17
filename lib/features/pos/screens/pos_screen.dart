import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../auth/providers/auth_provider.dart';

import '../../../app/theme.dart';
import '../../../core/models/product_model.dart';
import '../../../data/local/database_provider.dart';
import '../../../services/sync_service.dart';
import '../../../shared/widgets/sync_indicator.dart';
import '../providers/cart_provider.dart';
import '../providers/product_provider.dart';
import '../widgets/cart_panel.dart';
import '../widgets/category_tabs.dart';
import '../widgets/product_grid.dart';
import '../../products/screens/product_form_screen.dart';
import '../../../shared/widgets/barcode_scanner_dialog.dart';

class PosScreen extends ConsumerStatefulWidget {
  const PosScreen({super.key});

  @override
  ConsumerState<PosScreen> createState() => _PosScreenState();
}

class _PosScreenState extends ConsumerState<PosScreen>
    with SingleTickerProviderStateMixin {
  String _searchQuery = '';
  String _selectedCategory = 'All';
  final _searchController = TextEditingController();
  final _searchFocusNode = FocusNode();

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
    _searchFocusNode.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  void _addToCart(Product product) {
    final added = ref.read(cartProvider.notifier).addItem(product);

    ScaffoldMessenger.of(context).clearSnackBars();

    if (added) {
      HapticFeedback.lightImpact();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '+1 ${product.name}',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(milliseconds: 800),
          backgroundColor: NexusTheme.accentGreen,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          margin: EdgeInsets.only(
            bottom: MediaQuery.of(context).size.height - 100,
            left: MediaQuery.of(context).size.width * 0.55,
            right: 20,
          ),
        ),
      );
    } else {
      HapticFeedback.heavyImpact();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Only ${product.stockQty} ${product.name} in stock',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(milliseconds: 1200),
          backgroundColor: NexusTheme.warningAmber,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          margin: EdgeInsets.only(
            bottom: MediaQuery.of(context).size.height - 100,
            left: MediaQuery.of(context).size.width * 0.55,
            right: 20,
          ),
        ),
      );
    }
  }

  Future<void> _openScanner() async {
    final barcode = await showBarcodeScannerDialog(context);
    if (!mounted || barcode == null) return;

    // Look up product by barcode
    final productRepo = ref.read(productRepositoryProvider);
    final product = await productRepo.getByBarcode(barcode);
    if (!mounted) return;

    if (product != null) {
      _addToCart(product);
    } else {
      // Product not found — cashiers cannot create products
      final authState = ref.read(authProvider);
      if (authState.role == 'cashier') {
        HapticFeedback.heavyImpact();
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(
              'Product not found',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            behavior: SnackBarBehavior.floating,
            duration: const Duration(milliseconds: 1500),
            backgroundColor: NexusTheme.warningAmber,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
        return;
      }

      // Owner / Demo — open the same slide-from-right drawer used on Products page
      HapticFeedback.heavyImpact();
      showGeneralDialog(
        context: context,
        barrierDismissible: true,
        barrierLabel: 'Product Form',
        barrierColor: Colors.black.withValues(alpha: 0.3),
        transitionDuration: const Duration(milliseconds: 350),
        pageBuilder: (context, animation, secondaryAnimation) {
          return Align(
            alignment: Alignment.centerRight,
            child: ProductFormScreen(initialBarcode: barcode),
          );
        },
        transitionBuilder: (context, animation, secondaryAnimation, child) {
          final offsetAnimation = Tween<Offset>(
            begin: const Offset(1.0, 0.0),
            end: Offset.zero,
          ).animate(CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          ));
          return SlideTransition(position: offsetAnimation, child: child);
        },
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cartItems = ref.watch(cartProvider);
    final productsAsync = ref.watch(productsProvider);

    return FadeTransition(
      opacity: _fadeAnimation,
      child: Column(
        children: [
          // Top bar
          _buildTopBar(),

          // Main split view
          Expanded(
            child: Row(
              children: [
                // Left panel - Product grid (~65%)
                Expanded(
                  flex: 65,
                  child: Column(
                    children: [
                      // Category tabs
                      CategoryTabs(
                        selectedCategory: _selectedCategory,
                        onCategorySelected: (category) {
                          setState(() => _selectedCategory = category);
                        },
                      ),
                      // Product grid
                      Expanded(
                        child: productsAsync.when(
                          data: (products) => ProductGrid(
                            products: products,
                            searchQuery: _searchQuery,
                            selectedCategory: _selectedCategory,
                            onProductTap: _addToCart,
                          ),
                          loading: () => const Center(
                            child: CircularProgressIndicator(),
                          ),
                          error: (error, _) => Center(
                            child: Text('Error loading products: $error'),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Right panel - Cart (~35%)
                Expanded(
                  flex: 35,
                  child: CartPanel(
                    items: cartItems,
                    onClear: () =>
                        ref.read(cartProvider.notifier).clear(),
                    onCheckout: () => context.push('/checkout'),
                    onIncrement: (id) {
                        final added = ref.read(cartProvider.notifier).incrementItem(id);
                        if (!added) {
                          HapticFeedback.heavyImpact();
                          final item = cartItems.firstWhere(
                            (item) => item.product.id == id,
                          );
                          ScaffoldMessenger.of(context).clearSnackBars();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Only ${item.product.stockQty} ${item.product.name} in stock',
                                style: const TextStyle(fontWeight: FontWeight.w600),
                              ),
                              behavior: SnackBarBehavior.floating,
                              duration: const Duration(milliseconds: 1200),
                              backgroundColor: NexusTheme.warningAmber,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          );
                        }
                      },
                    onDecrement: (id) =>
                        ref.read(cartProvider.notifier).decrementItem(id),
                    onRemove: (id) =>
                        ref.read(cartProvider.notifier).removeItem(id),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopBar() {
    return ClipRRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            bottom: 12,
            top: 12 + MediaQuery.of(context).viewPadding.top,
          ),
          decoration: BoxDecoration(
            color: NexusTheme.surfaceWhite.withValues(alpha: 0.9),
            border: Border(
              bottom: BorderSide(
                color: NexusTheme.textSecondary.withValues(alpha: 0.06),
              ),
            ),
          ),
          child: Row(
            children: [
              // Title
              const Text(
                'Nexus POS',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: NexusTheme.primaryBlue,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(width: 20),

              // Search field
              Expanded(
                child: Container(
                  height: 42,
                  decoration: BoxDecoration(
                    color: NexusTheme.backgroundOffWhite,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: NexusTheme.textSecondary.withValues(alpha: 0.08),
                    ),
                  ),
                  child: TextField(
                    controller: _searchController,
                    focusNode: _searchFocusNode,
                    onChanged: (value) =>
                        setState(() => _searchQuery = value),
                    style: const TextStyle(
                      fontSize: 13,
                      color: NexusTheme.textPrimary,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Search products...',
                      hintStyle: TextStyle(
                        color:
                            NexusTheme.textSecondary.withValues(alpha: 0.4),
                        fontSize: 13,
                      ),
                      prefixIcon: Icon(
                        Icons.search_rounded,
                        size: 20,
                        color:
                            NexusTheme.textSecondary.withValues(alpha: 0.4),
                      ),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? GestureDetector(
                              onTap: () {
                                _searchController.clear();
                                setState(() => _searchQuery = '');
                                _searchFocusNode.unfocus();
                              },
                              child: Icon(
                                Icons.close_rounded,
                                size: 18,
                                color: NexusTheme.textSecondary
                                    .withValues(alpha: 0.4),
                              ),
                            )
                          : null,
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),

              // Sync indicator
              Builder(
                builder: (context) {
                  final snapshot = ref.watch(syncSnapshotProvider).maybeWhen(
                        data: (value) => value,
                        orElse: () => ref.read(syncServiceProvider)
                                ?.currentSnapshot ??
                            const SyncSnapshot(),
                      );
                  return SyncIndicator(
                    status: switch (snapshot.status) {
                      SyncStatus.synced => 'synced',
                      SyncStatus.syncing => 'syncing',
                      SyncStatus.pending => 'pending',
                      SyncStatus.offline => 'offline',
                      SyncStatus.error => 'error',
                    },
                    pendingCount: snapshot.pendingOperations,
                  );
                },
              ),
              const SizedBox(width: 10),

              // Scan button
              Container(
                height: 42,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      NexusTheme.primaryBlue,
                      NexusTheme.primaryBlue.withValues(alpha: 0.85),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: NexusTheme.primaryBlue.withValues(alpha: 0.25),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: ElevatedButton.icon(
                  onPressed: _openScanner,
                  icon: const Icon(Icons.qr_code_scanner_rounded, size: 18),
                  label: const Text(
                    'SCAN',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    foregroundColor: Colors.white,
                    shadowColor: Colors.transparent,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
