import 'dart:ui';

import 'package:flutter/material.dart';

import '../../../app/theme.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/models/cart_item_model.dart';
import '../../../shared/widgets/empty_state.dart';
import 'cart_item_tile.dart';

class CartPanel extends StatelessWidget {
  final List<CartItem> items;
  final VoidCallback onClear;
  final VoidCallback onCheckout;
  final Function(String productId) onIncrement;
  final Function(String productId) onDecrement;
  final Function(String productId) onRemove;

  const CartPanel({
    super.key,
    required this.items,
    required this.onClear,
    required this.onCheckout,
    required this.onIncrement,
    required this.onDecrement,
    required this.onRemove,
  });

  double get _subtotal =>
      items.fold(0.0, (sum, item) => sum + item.subtotal);

  double get _taxAmount =>
      double.parse((_subtotal * VAT_RATE).toStringAsFixed(2));

  double get _total =>
      double.parse((_subtotal + _taxAmount).toStringAsFixed(2));

  int get _itemCount =>
      items.fold(0, (sum, item) => sum + item.quantity);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: NexusTheme.surfaceWhite,
        border: Border(
          left: BorderSide(
            color: NexusTheme.textSecondary.withValues(alpha: 0.08),
          ),
        ),
      ),
      child: Column(
        children: [
          // Cart header
          _buildHeader(),

          // Divider
          Container(
            height: 1,
            color: NexusTheme.textSecondary.withValues(alpha: 0.06),
          ),

          // Cart items list
          Expanded(
            child: items.isEmpty
                ? const EmptyState(
                    icon: Icons.shopping_cart_outlined,
                    title: 'Cart is empty',
                    subtitle: 'Scan or tap a product to begin',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Container(
                        height: 1,
                        color: NexusTheme.textSecondary
                            .withValues(alpha: 0.04),
                      ),
                    ),
                    itemBuilder: (context, index) {
                      final item = items[index];
                      return CartItemTile(
                        item: item,
                        onIncrement: () => onIncrement(item.product.id),
                        onDecrement: () => onDecrement(item.product.id),
                        onRemove: () => onRemove(item.product.id),
                      );
                    },
                  ),
          ),

          // Cart footer with totals
          if (items.isNotEmpty) _buildFooter(context),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          const Text(
            'Cart',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: NexusTheme.textPrimary,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(width: 8),
          if (items.isNotEmpty)
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              transitionBuilder: (child, animation) =>
                  ScaleTransition(scale: animation, child: child),
              child: Container(
                key: ValueKey(_itemCount),
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: NexusTheme.primaryBlue.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '$_itemCount',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: NexusTheme.primaryBlue,
                  ),
                ),
              ),
            ),
          const Spacer(),
          if (items.isNotEmpty)
            GestureDetector(
              onTap: onClear,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: NexusTheme.errorRed.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'Clear',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: NexusTheme.errorRed,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildFooter(BuildContext context) {
    return ClipRRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
          decoration: BoxDecoration(
            color: NexusTheme.surfaceWhite.withValues(alpha: 0.95),
            border: Border(
              top: BorderSide(
                color: NexusTheme.textSecondary.withValues(alpha: 0.08),
              ),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 10,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: Column(
            children: [
              // Subtotal
              _buildTotalRow(
                'Subtotal',
                '${_subtotal.toStringAsFixed(2)} SAR',
                isSubtle: true,
              ),
              const SizedBox(height: 6),

              // VAT
              _buildTotalRow(
                'VAT (15%)',
                '${_taxAmount.toStringAsFixed(2)} SAR',
                isSubtle: true,
              ),
              const SizedBox(height: 10),

              // Divider
              Container(
                height: 1,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      NexusTheme.textSecondary.withValues(alpha: 0.0),
                      NexusTheme.textSecondary.withValues(alpha: 0.1),
                      NexusTheme.textSecondary.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // Total
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'TOTAL',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: NexusTheme.textPrimary,
                      letterSpacing: 0.5,
                    ),
                  ),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    transitionBuilder: (child, animation) =>
                        ScaleTransition(scale: animation, child: child),
                    child: Text(
                      '${_total.toStringAsFixed(2)} SAR',
                      key: ValueKey(_total),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: NexusTheme.textPrimary,
                        letterSpacing: -0.5,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Checkout button
              SizedBox(
                width: double.infinity,
                height: 52,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        NexusTheme.accentGreen,
                        NexusTheme.accentGreen.withValues(alpha: 0.85),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: NexusTheme.accentGreen.withValues(alpha: 0.3),
                        blurRadius: 14,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: ElevatedButton.icon(
                    onPressed: items.isEmpty ? null : onCheckout,
                    icon: const Icon(Icons.shopping_cart_checkout_rounded,
                        size: 20),
                    label: const Text(
                      'CHECKOUT',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      foregroundColor: Colors.white,
                      shadowColor: Colors.transparent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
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

  Widget _buildTotalRow(String label, String value, {bool isSubtle = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: isSubtle
                ? NexusTheme.textSecondary.withValues(alpha: 0.6)
                : NexusTheme.textPrimary,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 13,
            fontWeight: isSubtle ? FontWeight.w500 : FontWeight.w700,
            color: isSubtle
                ? NexusTheme.textSecondary.withValues(alpha: 0.7)
                : NexusTheme.textPrimary,
          ),
        ),
      ],
    );
  }
}
