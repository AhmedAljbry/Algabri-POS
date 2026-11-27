import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/sale_totals.dart';
import '../../../core/models/cart_item_model.dart';
import '../../../core/models/product_model.dart';

class CartNotifier extends StateNotifier<List<CartItem>> {
  CartNotifier() : super([]);

  /// Returns false if stock limit would be exceeded.
  bool addItem(Product product) {
    final index = state.indexWhere((item) => item.product.id == product.id);
    final currentQty = index >= 0 ? state[index].quantity : 0;

    if (currentQty >= product.stockQty) {
      return false;
    }

    if (index >= 0) {
      final updated = List<CartItem>.from(state);
      updated[index] = updated[index].copyWith(
        quantity: updated[index].quantity + 1,
      );
      state = updated;
    } else {
      state = [...state, CartItem(product: product, quantity: 1)];
    }
    return true;
  }

  /// Returns false if stock limit would be exceeded.
  bool incrementItem(String productId) {
    final item = state.firstWhere((item) => item.product.id == productId);
    if (item.quantity >= item.product.stockQty) {
      return false;
    }

    state = state.map((item) {
      if (item.product.id == productId) {
        return item.copyWith(quantity: item.quantity + 1);
      }
      return item;
    }).toList();
    return true;
  }

  void removeItem(String productId) {
    state = state.where((item) => item.product.id != productId).toList();
  }

  void decrementItem(String productId) {
    final item = state.firstWhere((item) => item.product.id == productId);
    if (item.quantity <= 1) {
      removeItem(productId);
    } else {
      state = state.map((item) {
        if (item.product.id == productId) {
          final quantity = item.quantity - 1;
          final maximum = toMinor(item.product.price) * quantity;
          return item.copyWith(
            quantity: quantity,
            discountMinor: item.discountMinor.clamp(0, maximum),
          );
        }
        return item;
      }).toList();
    }
  }

  void discountItem(String id, int minor) {
    state = [
      for (final line in state)
        line.product.id == id ? line.copyWith(discountMinor: minor) : line,
    ];
  }

  void restore(List<CartItem> items) => state = List.of(items);

  void clear() {
    state = [];
  }

  bool get isEmpty => state.isEmpty;

  int get itemCount => state.fold(0, (sum, item) => sum + item.quantity);
}

final cartProvider = StateNotifierProvider<CartNotifier, List<CartItem>>((ref) {
  return CartNotifier();
});

final activeDraftProvider = StateProvider<String?>((ref) => null);
