import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app/theme.dart';
import '../../../core/models/product_model.dart';

class ProductCard extends StatefulWidget {
  final Product product;
  final VoidCallback onTap;

  const ProductCard({
    super.key,
    required this.product,
    required this.onTap,
  });

  @override
  State<ProductCard> createState() => _ProductCardState();
}

class _ProductCardState extends State<ProductCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _scaleController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _scaleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 120),
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.95).animate(
      CurvedAnimation(parent: _scaleController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _scaleController.dispose();
    super.dispose();
  }

  /// Returns category-specific gradient colors for the product placeholder.
  List<Color> _getCategoryColors(String category) {
    switch (category) {
      case 'Food':
        return [const Color(0xFFFFF7ED), const Color(0xFFFFEDD5)];
      case 'Beverages':
        return [const Color(0xFFEFF6FF), const Color(0xFFDBEAFE)];
      case 'Snacks':
        return [const Color(0xFFFAF5FF), const Color(0xFFF3E8FF)];
      case 'Dairy':
        return [const Color(0xFFECFEFF), const Color(0xFFCFFAFE)];
      case 'Household':
        return [const Color(0xFFF0FDFA), const Color(0xFFCCFBF1)];
      case 'Personal Care':
        return [const Color(0xFFFDF2F8), const Color(0xFFFCE7F3)];
      default:
        return [const Color(0xFFF9FAFB), const Color(0xFFF3F4F6)];
    }
  }

  Color _getCategoryAccent(String category) {
    switch (category) {
      case 'Food':
        return const Color(0xFFC2410C);
      case 'Beverages':
        return const Color(0xFF1D4ED8);
      case 'Snacks':
        return const Color(0xFF7C3AED);
      case 'Dairy':
        return const Color(0xFF0891B2);
      case 'Household':
        return const Color(0xFF0D9488);
      case 'Personal Care':
        return const Color(0xFFDB2777);
      default:
        return const Color(0xFF6B7280);
    }
  }

  IconData _getCategoryIcon(String category) {
    switch (category) {
      case 'Food':
        return Icons.restaurant_rounded;
      case 'Beverages':
        return Icons.local_cafe_rounded;
      case 'Snacks':
        return Icons.cookie_rounded;
      case 'Dairy':
        return Icons.egg_rounded;
      case 'Household':
        return Icons.cleaning_services_rounded;
      case 'Personal Care':
        return Icons.spa_rounded;
      default:
        return Icons.inventory_2_rounded;
    }
  }

  Widget _buildPlaceholder(List<Color> colors, Color accent) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
      ),
      child: Center(
        child: Icon(
          _getCategoryIcon(widget.product.category),
          size: 36,
          color: accent.withValues(alpha: 0.4),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    final colors = _getCategoryColors(product.category);
    final accent = _getCategoryAccent(product.category);
    final isOutOfStock = product.isOutOfStock;

    return GestureDetector(
      onTapDown: (_) {
        if (!isOutOfStock) _scaleController.forward();
      },
      onTapUp: (_) {
        _scaleController.reverse();
        if (isOutOfStock) {
          HapticFeedback.heavyImpact();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('${product.name} is out of stock'),
              behavior: SnackBarBehavior.floating,
              backgroundColor: NexusTheme.errorRed,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          );
        } else {
          HapticFeedback.lightImpact();
          widget.onTap();
        }
      },
      onTapCancel: () => _scaleController.reverse(),
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: Container(
          decoration: BoxDecoration(
            color: NexusTheme.surfaceWhite,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: NexusTheme.textSecondary.withValues(alpha: 0.06),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
              BoxShadow(
                color: accent.withValues(alpha: 0.04),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Stack(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Product image
                    Expanded(
                      flex: 3,
                      child: product.imageUrl != null
                          ? CachedNetworkImage(
                              imageUrl: product.imageUrl!,
                              fit: BoxFit.cover,
                              placeholder: (context, url) => Container(
                                color: NexusTheme.backgroundOffWhite,
                                child: const Center(
                                  child: SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  ),
                                ),
                              ),
                              errorWidget: (context, url, error) => _buildPlaceholder(colors, accent),
                            )
                          : _buildPlaceholder(colors, accent),
                    ),

                    // Product info
                    Expanded(
                      flex: 2,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              product.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: NexusTheme.textPrimary,
                                letterSpacing: -0.2,
                                height: 1.2,
                              ),
                            ),
                            Row(
                              mainAxisAlignment:
                                  MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  '${product.price.toStringAsFixed(2)} SAR',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: accent,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                                if (product.isLowStock)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: NexusTheme.warningAmber
                                          .withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      '${product.stockQty}',
                                      style: const TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        color: NexusTheme.warningAmber,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),

                // Out of stock overlay
                if (isOutOfStock)
                  Positioned.fill(
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.75),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: NexusTheme.errorRed.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color:
                                  NexusTheme.errorRed.withValues(alpha: 0.2),
                            ),
                          ),
                          child: const Text(
                            'Out of Stock',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: NexusTheme.errorRed,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
