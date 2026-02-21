import 'models/product_model.dart';
import 'models/cart_item_model.dart';
import 'models/order_model.dart';
import 'constants/app_constants.dart';

/// 20 demo products from PRD Appendix A.
final List<Product> dummyProducts = [
  const Product(
    id: 'p001',
    barcode: '6290090700018',
    name: 'Heinz Ketchup',
    price: 15.00,
    category: 'Food',
    stockQty: 25,
  ),
  const Product(
    id: 'p002',
    barcode: '5449000000996',
    name: 'Coca-Cola 330ml',
    price: 3.00,
    category: 'Beverages',
    stockQty: 48,
  ),
  const Product(
    id: 'p003',
    barcode: '6281001210013',
    name: 'Arabic Bread',
    price: 2.50,
    category: 'Food',
    stockQty: 15,
  ),
  const Product(
    id: 'p004',
    barcode: '6281007038454',
    name: 'Almarai Full Cream Milk 1L',
    price: 7.50,
    category: 'Dairy',
    stockQty: 20,
  ),
  const Product(
    id: 'p005',
    barcode: '6281036111012',
    name: "Lay's Classic Chips",
    price: 5.00,
    category: 'Snacks',
    stockQty: 35,
  ),
  const Product(
    id: 'p006',
    barcode: '4015400869009',
    name: 'Fairy Dish Soap 500ml',
    price: 12.00,
    category: 'Household',
    stockQty: 10,
  ),
  const Product(
    id: 'p007',
    barcode: '6281048147120',
    name: 'Puck Cream Cheese',
    price: 22.00,
    category: 'Dairy',
    stockQty: 18,
  ),
  const Product(
    id: 'p008',
    barcode: '6281036072017',
    name: 'Pepsi 330ml',
    price: 3.00,
    category: 'Beverages',
    stockQty: 40,
  ),
  const Product(
    id: 'p009',
    barcode: '6281073210013',
    name: 'Al Kabeer Chicken Nuggets',
    price: 28.00,
    category: 'Food',
    stockQty: 8,
  ),
  const Product(
    id: 'p010',
    barcode: '6281001210990',
    name: 'Colgate Toothpaste',
    price: 14.00,
    category: 'Personal Care',
    stockQty: 22,
  ),
  const Product(
    id: 'p011',
    barcode: '7613036087933',
    name: 'Nescafe Classic 100g',
    price: 25.00,
    category: 'Beverages',
    stockQty: 12,
  ),
  const Product(
    id: 'p012',
    barcode: '8996003060018',
    name: 'Indomie Noodles 5-Pack',
    price: 6.00,
    category: 'Food',
    stockQty: 30,
  ),
  const Product(
    id: 'p013',
    barcode: '6281057005017',
    name: 'Nadec Yogurt 400g',
    price: 5.50,
    category: 'Dairy',
    stockQty: 16,
  ),
  const Product(
    id: 'p014',
    barcode: '6281031260013',
    name: 'Persil Detergent 3kg',
    price: 45.00,
    category: 'Household',
    stockQty: 5,
  ),
  const Product(
    id: 'p015',
    barcode: '6294003563530',
    name: 'KitKat 4-Finger',
    price: 4.00,
    category: 'Snacks',
    stockQty: 50,
  ),
  const Product(
    id: 'p016',
    barcode: '6281036050015',
    name: 'Aquafina Water 500ml',
    price: 1.00,
    category: 'Beverages',
    stockQty: 48,
  ),
  const Product(
    id: 'p017',
    barcode: '6281007049931',
    name: 'Almarai Eggs 15-pack',
    price: 18.00,
    category: 'Food',
    stockQty: 10,
  ),
  const Product(
    id: 'p018',
    barcode: '6295120000182',
    name: 'Dettol Soap',
    price: 8.00,
    category: 'Personal Care',
    stockQty: 20,
  ),
  const Product(
    id: 'p019',
    barcode: '6294003585334',
    name: 'Galaxy Chocolate 90g',
    price: 6.50,
    category: 'Snacks',
    stockQty: 28,
  ),
  const Product(
    id: 'p020',
    barcode: '6281057007011',
    name: 'Saudia Apple Juice 1L',
    price: 6.00,
    category: 'Beverages',
    stockQty: 14,
  ),
];

/// Sample cart items for previewing the cart panel.
final List<CartItem> dummySampleCart = [
  CartItem(product: dummyProducts[0], quantity: 1), // Heinz Ketchup
  CartItem(product: dummyProducts[1], quantity: 2), // Coca-Cola
  CartItem(product: dummyProducts[2], quantity: 1), // Arabic Bread
  CartItem(product: dummyProducts[4], quantity: 3), // Lay's Chips
];

/// 15 historical demo orders spread over the past 7 days.
final List<Order> dummyOrders = _generateDummyOrders();

List<Order> _generateDummyOrders() {
  final now = DateTime.now();
  final orders = <Order>[];

  // Pre-defined order compositions for realistic variety
  final orderSpecs = <List<List<int>>>[
    // [productIndex, quantity]
    [[1, 2], [2, 3], [15, 4]],                    // Order 1
    [[0, 1], [4, 2]],                              // Order 2
    [[6, 1], [3, 2], [12, 1]],                     // Order 3
    [[10, 1], [14, 3], [18, 2]],                   // Order 4
    [[7, 4], [11, 2]],                             // Order 5
    [[5, 1], [9, 1], [17, 2]],                     // Order 6
    [[8, 1], [2, 2], [15, 6]],                     // Order 7
    [[13, 1], [6, 1]],                             // Order 8
    [[1, 3], [7, 3], [14, 2], [18, 1]],            // Order 9
    [[16, 1], [3, 1], [12, 2]],                    // Order 10
    [[0, 2], [19, 3]],                             // Order 11
    [[4, 4], [10, 1], [15, 2]],                    // Order 12
    [[9, 1], [17, 1]],                             // Order 13
    [[11, 3], [1, 2], [8, 1], [2, 1]],             // Order 14
    [[6, 2], [13, 1], [19, 2], [5, 1]],            // Order 15
  ];

  // Distribute across past 7 days with realistic hours
  final dayOffsets = [0, 0, 0, 1, 1, 2, 2, 2, 3, 3, 4, 5, 5, 6, 6];
  final hours = [9, 11, 14, 10, 16, 9, 12, 15, 11, 13, 10, 14, 16, 9, 17];
  final cashiers = ['Ahmed', 'Sara', 'Ahmed', 'Sara', 'Ahmed'];

  for (var i = 0; i < orderSpecs.length; i++) {
    final spec = orderSpecs[i];
    final items = <OrderItem>[];
    var subtotal = 0.0;

    for (var j = 0; j < spec.length; j++) {
      final productIdx = spec[j][0];
      final qty = spec[j][1];
      final product = dummyProducts[productIdx];
      final itemSubtotal = product.price * qty;
      subtotal += itemSubtotal;

      items.add(OrderItem(
        id: 'oi-${i + 1}-${j + 1}',
        productId: product.id,
        productName: product.name,
        productPrice: product.price,
        quantity: qty,
        subtotal: itemSubtotal,
      ));
    }

    final taxAmount = double.parse((subtotal * VAT_RATE).toStringAsFixed(2));
    final total = double.parse((subtotal + taxAmount).toStringAsFixed(2));
    final isCash = i % 2 == 0;
    final amountReceived = isCash
        ? (total / 10).ceil() * 10.0 // Round up to nearest 10
        : null;

    final createdAt = DateTime(
      now.year,
      now.month,
      now.day - dayOffsets[i],
      hours[i],
      (i * 7 + 13) % 60, // Varied minutes
    );

    final dateStr =
        '${createdAt.year}${createdAt.month.toString().padLeft(2, '0')}${createdAt.day.toString().padLeft(2, '0')}';

    orders.add(Order(
      id: 'ord-${i + 1}',
      invoiceNumber: 'INV-$dateStr-${(i + 1).toString().padLeft(3, '0')}',
      cashierName: cashiers[i % cashiers.length],
      subtotal: subtotal,
      taxAmount: taxAmount,
      total: total,
      paymentMethod: isCash ? 'cash' : 'card_simulated',
      amountReceived: amountReceived,
      changeAmount:
          amountReceived != null ? amountReceived - total : null,
      isSynced: i < 10, // First 10 synced, last 5 pending
      createdAt: createdAt,
      items: items,
    ));
  }

  // Sort newest first
  orders.sort((a, b) => b.createdAt.compareTo(a.createdAt));
  return orders;
}
