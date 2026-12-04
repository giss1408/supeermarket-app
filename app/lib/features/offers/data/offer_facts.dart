/// Figures shown next to an offer. Display only: invalid input gives null.
library;

import '../../../core/money/xof.dart';

/// Whole percentage taken off the old price, rounded down so it never
/// overstates the discount. Null when it is under 1 %.
int? discountPercent(String price, String? oldPrice) {
  final now = double.tryParse(price);
  final before = oldPrice == null ? null : double.tryParse(oldPrice);
  if (now == null || before == null || before <= 0) return null;
  final percent = ((before - now) * 100 / before + 1e-9).floor();
  return percent < 1 ? null : percent;
}

const _perBase = {
  'g': (factor: 0.001, base: 'kg'),
  'kg': (factor: 1.0, base: 'kg'),
  'ml': (factor: 0.001, base: 'L'),
  'cl': (factor: 0.01, base: 'L'),
  'l': (factor: 1.0, base: 'L'),
};

/// `1 600 F CFA / kg`, or null when the product has no usable size.
String? unitPriceLabel(String price, String? sizeQuantity, String sizeUnit) {
  final amount = double.tryParse(price);
  final quantity = sizeQuantity == null ? null : double.tryParse(sizeQuantity);
  final per = _perBase[sizeUnit];
  if (amount == null || quantity == null || quantity <= 0 || per == null) {
    return null;
  }
  final perBase = (amount / (quantity * per.factor)).round();
  return '${formatXof('$perBase')} / ${per.base}';
}

/// Calendar days from the day of [now] to the ISO date [isoDate].
int? daysUntil(String isoDate, DateTime now) {
  final date = DateTime.tryParse(isoDate);
  if (date == null) return null;
  return DateTime.utc(date.year, date.month, date.day)
      .difference(DateTime.utc(now.year, now.month, now.day))
      .inDays;
}
