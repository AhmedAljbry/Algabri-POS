import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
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
    final item = state.firstWhere(
      (item) => item.product.id == productId,
    );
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
    final item = state.firstWhere(
      (item) => item.product.id == productId,
    );
    if (item.quantity <= 1) {
      removeItem(productId);
    } else {
      state = state.map((item) {
        if (item.product.id == productId) {
          return item.copyWith(quantity: item.quantity - 1);
        }
        return item;
      }).toList();
    }
  }

  void clear() {
    state = [];
  }

  double get subtotal =>
      state.fold(0.0, (sum, item) => sum + item.subtotal);

  double get taxAmount =>
      double.parse((subtotal * VAT_RATE).toStringAsFixed(2));

  double get total =>
      double.parse((subtotal + taxAmount).toStringAsFixed(2));

  bool get isEmpty => state.isEmpty;

  int get itemCount =>
      state.fold(0, (sum, item) => sum + item.quantity);
}

final cartProvider =
    StateNotifierProvider<CartNotifier, List<CartItem>>((ref) {
  return CartNotifier();
});
