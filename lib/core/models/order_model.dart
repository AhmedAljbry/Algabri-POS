/// Represents a completed order for display in order history.
class Order {
  final InvoiceIssuer? issuer;
  final String id;
  final String invoiceNumber;
  final String cashierName;
  final double subtotal;
  final double taxAmount;
  final double total;
  final String paymentMethod; // 'cash', 'card_external', or 'bank_transfer'
  final double? amountReceived;
  final double? changeAmount;
  final DateTime createdAt;
  final List<OrderItem> items;

  const Order({
    required this.id,
    this.issuer,
    required this.invoiceNumber,
    required this.cashierName,
    required this.subtotal,
    required this.taxAmount,
    required this.total,
    required this.paymentMethod,
    this.amountReceived,
    this.changeAmount,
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

class InvoiceIssuer {
  const InvoiceIssuer({
    required this.name,
    required this.address,
    required this.vatNumber,
    required this.currency,
    required this.taxBasisPoints,
    required this.taxIncluded,
    required this.discountMinor,
    this.customerId,
  });

  factory InvoiceIssuer.fromJson(Map<String, dynamic> json) => InvoiceIssuer(
    name: json['name'] as String,
    address: json['address'] as String,
    vatNumber: json['vatNumber'] as String,
    currency: json['currency'] as String,
    taxBasisPoints: json['taxBasisPoints'] as int,
    taxIncluded: json['taxIncluded'] as bool,
    discountMinor: json['discountMinor'] as int,
    customerId: json['customerId'] as String?,
  );

  final String name;
  final String address;
  final String vatNumber;
  final String currency;
  final int taxBasisPoints;
  final bool taxIncluded;
  final int discountMinor;
  final String? customerId;

  Map<String, dynamic> toJson() => {
    'name': name,
    'address': address,
    'vatNumber': vatNumber,
    'currency': currency,
    'taxBasisPoints': taxBasisPoints,
    'taxIncluded': taxIncluded,
    'discountMinor': discountMinor,
    'customerId': customerId,
  };
}
