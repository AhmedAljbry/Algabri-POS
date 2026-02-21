// ignore_for_file: constant_identifier_names

/// VAT rate applied to all orders (15% as per Saudi ZATCA regulations).
const double VAT_RATE = 0.15;

/// Currency code used throughout the app.
const String CURRENCY = 'SAR';

/// Predefined product categories.
/// 'All' is used only for filtering in the UI — not stored in the database.
const List<String> PRODUCT_CATEGORIES = [
  'All',
  'Food',
  'Beverages',
  'Snacks',
  'Dairy',
  'Household',
  'Personal Care',
  'Other',
];

/// Categories that can be assigned to a product (excludes 'All').
const List<String> ASSIGNABLE_CATEGORIES = [
  'Food',
  'Beverages',
  'Snacks',
  'Dairy',
  'Household',
  'Personal Care',
  'Other',
];
