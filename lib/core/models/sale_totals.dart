import 'cart_item_model.dart';

int toMinor(double value) {
  if (!value.isFinite || value < 0 || value > 999999999.99) {
    throw const FormatException('Invalid monetary amount.');
  }
  return (value * 100).round();
}

int? parseMinor(String raw) {
  final text = raw
      .trim()
      .replaceAll(',', '.')
      .replaceAll('\u066b', '.')
      .replaceAllMapped(
        RegExp(r'[\u0660-\u0669\u06f0-\u06f9]'),
        (digit) => (digit[0]!.codeUnitAt(0) % 16).toString(),
      );
  final parts = RegExp(r'^(\d{1,9})(?:\.(\d{1,2}))?$').firstMatch(text);
  if (parts == null) return null;
  return int.parse(parts[1]!) * 100 +
      int.parse((parts[2] ?? '').padRight(2, '0'));
}

double fromMinor(int amount) => amount / 100;

class SaleTotals {
  const SaleTotals(
    this.subtotalMinor,
    this.taxMinor,
    this.totalMinor,
    this.discountMinor,
  );

  factory SaleTotals.calculate(
    List<CartItem> items, {
    required int taxBasisPoints,
    required bool taxIncluded,
    int discountMinor = 0,
  }) {
    final sale = items.fold(0, (sum, line) => sum + line.subtotalMinor);
    if (discountMinor < 0 ||
        discountMinor > sale ||
        taxBasisPoints < 0 ||
        taxBasisPoints > 10000) {
      throw const FormatException('Invalid discount or tax rate.');
    }
    final afterDiscount = sale - discountMinor;
    final divisor = taxIncluded ? 10000 + taxBasisPoints : 10000;
    final tax =
        ((BigInt.from(afterDiscount) * BigInt.from(taxBasisPoints) +
                    BigInt.from(divisor ~/ 2)) ~/
                BigInt.from(divisor))
            .toInt();
    return taxIncluded
        ? SaleTotals(afterDiscount - tax, tax, afterDiscount, discountMinor)
        : SaleTotals(afterDiscount, tax, afterDiscount + tax, discountMinor);
  }

  final int subtotalMinor;
  final int taxMinor;
  final int totalMinor;
  final int discountMinor;
}
