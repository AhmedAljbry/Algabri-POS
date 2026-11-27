import 'product_model.dart';
import 'sale_totals.dart';

class CartItem {
  const CartItem({
    required this.product,
    required this.quantity,
    this.discountMinor = 0,
  });

  final Product product;
  final int quantity;
  final int discountMinor;

  int get subtotalMinor => toMinor(product.price) * quantity - discountMinor;
  double get subtotal => fromMinor(subtotalMinor);

  CartItem copyWith({int? quantity, int? discountMinor}) => CartItem(
    product: product,
    quantity: quantity ?? this.quantity,
    discountMinor: discountMinor ?? this.discountMinor,
  );
}
