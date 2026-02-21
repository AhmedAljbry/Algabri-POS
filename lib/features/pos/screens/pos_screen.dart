import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../core/dummy_data.dart';
import '../../../core/models/cart_item_model.dart';
import '../../../core/models/product_model.dart';
import '../../../shared/widgets/sync_indicator.dart';
import '../widgets/cart_panel.dart';
import '../widgets/category_tabs.dart';
import '../widgets/product_grid.dart';

class PosScreen extends StatefulWidget {
  const PosScreen({super.key});

  @override
  State<PosScreen> createState() => _PosScreenState();
}

class _PosScreenState extends State<PosScreen>
    with SingleTickerProviderStateMixin {
  String _searchQuery = '';
  String _selectedCategory = 'All';
  final List<CartItem> _cartItems = List.from(dummySampleCart);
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
    setState(() {
      final existingIndex =
          _cartItems.indexWhere((item) => item.product.id == product.id);
      if (existingIndex >= 0) {
        final existing = _cartItems[existingIndex];
        _cartItems[existingIndex] =
            existing.copyWith(quantity: existing.quantity + 1);
      } else {
        _cartItems.add(CartItem(product: product, quantity: 1));
      }
    });

    HapticFeedback.lightImpact();
    ScaffoldMessenger.of(context).clearSnackBars();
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
  }

  void _incrementItem(String productId) {
    setState(() {
      final index =
          _cartItems.indexWhere((item) => item.product.id == productId);
      if (index >= 0) {
        final item = _cartItems[index];
        _cartItems[index] = item.copyWith(quantity: item.quantity + 1);
      }
    });
  }

  void _decrementItem(String productId) {
    setState(() {
      final index =
          _cartItems.indexWhere((item) => item.product.id == productId);
      if (index >= 0) {
        final item = _cartItems[index];
        if (item.quantity > 1) {
          _cartItems[index] = item.copyWith(quantity: item.quantity - 1);
        } else {
          _cartItems.removeAt(index);
        }
      }
    });
  }

  void _removeItem(String productId) {
    setState(() {
      _cartItems.removeWhere((item) => item.product.id == productId);
    });
  }

  void _clearCart() {
    setState(() => _cartItems.clear());
  }

  @override
  Widget build(BuildContext context) {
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
                        child: ProductGrid(
                          products: dummyProducts,
                          searchQuery: _searchQuery,
                          selectedCategory: _selectedCategory,
                          onProductTap: _addToCart,
                        ),
                      ),
                    ],
                  ),
                ),

                // Right panel - Cart (~35%)
                Expanded(
                  flex: 35,
                  child: CartPanel(
                    items: _cartItems,
                    onClear: _clearCart,
                    onCheckout: () => context.push('/checkout'),
                    onIncrement: _incrementItem,
                    onDecrement: _decrementItem,
                    onRemove: _removeItem,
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
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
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
              const SyncIndicator(),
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
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: const Text('Scanner coming soon'),
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    );
                  },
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
