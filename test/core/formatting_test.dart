import 'package:flutter_test/flutter_test.dart';
import 'package:smartkabari/core/formatting/money.dart';
import 'package:smartkabari/core/formatting/weight.dart';
import 'package:smartkabari/core/pricing/estimate.dart';

void main() {
  test('formats paisa without unnecessary decimals', () {
    expect(Money.format(124000), 'Rs 1,240');
    expect(Money.format(3750), 'Rs 37.50');
  });
  test('parses kilograms as grams', () {
    expect(Weight.parseKg('9.6'), 9600);
    expect(Weight.parseKg('0.333'), 333);
    expect(Weight.parseKg('-1'), isNull);
  });
  test('rounds line totals half up', () {
    expect(Pricing.lineTotalPaisa(9600, 3000), 28800);
    expect(Pricing.lineTotalPaisa(1800, 32000), 57600);
  });
}
