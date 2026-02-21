import 'package:flutter/material.dart';

import '../../../core/models/product_model.dart';
import '../../../shared/widgets/empty_state.dart';
import 'product_card.dart';

class ProductGrid extends StatelessWidget {
  final List<Product> products;
  final String searchQuery;
  final String selectedCategory;
  final Function(Product) onProductTap;

  const ProductGrid({
    super.key,
    required this.products,
    required this.searchQuery,
    required this.selectedCategory,
    required this.onProductTap,
  });

  List<Product> get _filteredProducts {
    return products.where((p) {
      if (p.isDeleted) return false;

      // Category filter
      if (selectedCategory != 'All' && p.category != selectedCategory) {
        return false;
      }

      // Search filter
      if (searchQuery.isNotEmpty) {
        final query = searchQuery.toLowerCase();
        final matchesName = p.name.toLowerCase().contains(query);
        final matchesBarcode =
            p.barcode?.toLowerCase().contains(query) ?? false;
        if (!matchesName && !matchesBarcode) return false;
      }

      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredProducts;

    if (filtered.isEmpty) {
      return const EmptyState(
        icon: Icons.search_off_rounded,
        title: 'No products found',
        subtitle: 'Try a different search or category',
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final crossAxisCount = constraints.maxWidth >= 1200
            ? 4
            : constraints.maxWidth >= 800
                ? 3
                : 2;

        return GridView.builder(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            crossAxisSpacing: 14,
            mainAxisSpacing: 14,
            childAspectRatio: 0.82,
          ),
          itemCount: filtered.length,
          itemBuilder: (context, index) {
            final product = filtered[index];
            return ProductCard(
              product: product,
              onTap: () => onProductTap(product),
            );
          },
        );
      },
    );
  }
}
