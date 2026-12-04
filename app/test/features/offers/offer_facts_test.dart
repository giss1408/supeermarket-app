import 'package:flutter_test/flutter_test.dart';
import 'package:supermarket_app/core/money/xof.dart';
import 'package:supermarket_app/features/offers/data/offer_facts.dart';

void main() {
  test('discount is the whole percentage taken off, never rounded up', () {
    expect(discountPercent('750.00', '1000.00'), 25);
    expect(discountPercent('5500.00', '7500.00'), 26);
    expect(discountPercent('1000.00', null), isNull);
    expect(discountPercent('999.00', '1000.00'), isNull);
    expect(discountPercent('abc', '1000.00'), isNull);
    expect(discountPercent('1000.00', '0'), isNull);
  });

  test('unit price is per kilogram or per litre', () {
    String? label(String? quantity, String unit) =>
        unitPriceLabel('800.00', quantity, unit);
    expect(label('500.000', 'g'), '${formatXof('1600')} / kg');
    expect(label('2.000', 'kg'), '${formatXof('400')} / kg');
    expect(label('250.000', 'ml'), '${formatXof('3200')} / L');
    expect(label('33.000', 'cl'), '${formatXof('2424')} / L');
    expect(label('1.500', 'l'), '${formatXof('533')} / L');
  });

  test('no unit price without a usable size', () {
    expect(unitPriceLabel('800.00', null, ''), isNull);
    expect(unitPriceLabel('800.00', '0', 'g'), isNull);
    expect(unitPriceLabel('800.00', '5', 'lb'), isNull);
    expect(unitPriceLabel('abc', '5', 'kg'), isNull);
  });

  test('days are counted by calendar day', () {
    final now = DateTime(2026, 10, 29, 23, 59);
    expect(daysUntil('2026-10-29', now), 0);
    expect(daysUntil('2026-11-04', now), 6);
    expect(daysUntil('2026-10-28', now), -1);
    expect(daysUntil('bad', now), isNull);
  });
}
