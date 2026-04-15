/// Plain Dart model representing a product in the catalog.
///
/// This is a UI-first model with no database dependencies.
/// It will later be mapped from/to Drift-generated companion classes.
class Product {
  final String id;
  final String? barcode;
  final String name;
  final double price;
  final String category;
  final int stockQty;
  final String? imageFilename;
  final String? imageUrl;
  final bool isDeleted;

  const Product({
    required this.id,
    this.barcode,
    required this.name,
    required this.price,
    required this.category,
    required this.stockQty,
    this.imageFilename,
    this.imageUrl,
    this.isDeleted = false,
  });

  /// Whether the product is out of stock.
  bool get isOutOfStock => stockQty <= 0;

  /// Whether the product has low stock (1-4 remaining).
  bool get isLowStock => stockQty > 0 && stockQty < 5;

  Product copyWith({
    String? id,
    String? barcode,
    String? name,
    double? price,
    String? category,
    int? stockQty,
    String? imageFilename,
    String? imageUrl,
    bool? isDeleted,
  }) {
    return Product(
      id: id ?? this.id,
      barcode: barcode ?? this.barcode,
      name: name ?? this.name,
      price: price ?? this.price,
      category: category ?? this.category,
      stockQty: stockQty ?? this.stockQty,
      imageFilename: imageFilename ?? this.imageFilename,
      imageUrl: imageUrl ?? this.imageUrl,
      isDeleted: isDeleted ?? this.isDeleted,
    );
  }
}
