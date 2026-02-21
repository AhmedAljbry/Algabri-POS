/// Represents a completed order for display in order history.
class Order {
  final String id;
  final String invoiceNumber;
  final String cashierName;
  final double subtotal;
  final double taxAmount;
  final double total;
  final String paymentMethod; // 'cash' or 'card_simulated'
  final double? amountReceived;
  final double? changeAmount;
  final bool isSynced;
  final DateTime createdAt;
  final List<OrderItem> items;

  const Order({
    required this.id,
    required this.invoiceNumber,
    required this.cashierName,
    required this.subtotal,
    required this.taxAmount,
    required this.total,
    required this.paymentMethod,
    this.amountReceived,
    this.changeAmount,
    required this.isSynced,
    required this.createdAt,
    required this.items,
  });
}

/// A single line item within an order.
///
/// `productName` and `productPrice` are denormalized snapshots
/// captured at the time of sale — the original product may be
/// edited or soft-deleted later without affecting this record.
class OrderItem {
  final String id;
  final String productId;
  final String productName;
  final double productPrice;
  final int quantity;
  final double subtotal;

  const OrderItem({
    required this.id,
    required this.productId,
    required this.productName,
    required this.productPrice,
    required this.quantity,
    required this.subtotal,
  });
}
