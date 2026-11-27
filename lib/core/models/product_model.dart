/// Plain Dart model representing a product in the catalog.
///
/// This is a UI-first model with no database dependencies.
/// It will later be mapped from/to Drift-generated companion classes.
class Product {
  final String id;
  final String? barcode;
  final String name;
  final double price;
  final double cost;
  final int minimumStock;
  final String? sku;
  final String category;
  final int stockQty;
  final String? imageFilename;
  final bool isDeleted;

  const Product({
    required this.id,
    this.barcode,
    required this.name,
    required this.price,
    this.cost = 0,
    this.minimumStock = 4,
    this.sku,
    required this.category,
    required this.stockQty,
    this.imageFilename,
    this.isDeleted = false,
  });

  /// Whether the product is out of stock.
  bool get isOutOfStock => stockQty <= 0;

  /// Whether the product has low stock (1-4 remaining).
  bool get isLowStock => stockQty > 0 && stockQty <= minimumStock;

  Product copyWith({
    String? id,
    String? barcode,
    String? name,
    double? price,
    double? cost,
    int? minimumStock,
    String? sku,
    String? category,
    int? stockQty,
    String? imageFilename,
    bool? isDeleted,
  }) {
    return Product(
      id: id ?? this.id,
      barcode: barcode ?? this.barcode,
      name: name ?? this.name,
      price: price ?? this.price,
      cost: cost ?? this.cost,
      minimumStock: minimumStock ?? this.minimumStock,
      sku: sku ?? this.sku,
      category: category ?? this.category,
      stockQty: stockQty ?? this.stockQty,
      imageFilename: imageFilename ?? this.imageFilename,
      isDeleted: isDeleted ?? this.isDeleted,
    );
  }
}
