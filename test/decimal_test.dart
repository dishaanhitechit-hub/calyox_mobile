import 'package:clayox_mobile/core/format/decimal.dart';
import 'package:clayox_mobile/core/format/words.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('estimates like the server, without losing digits', () {
    expect(estimateLine(quantity: '80', price: '380', rate: '18'), (
      net: '30400.00',
      tax: '5472.00',
      total: '35872.00',
    ));
    // Half up per line: 0.125 becomes 0.13.
    expect(estimateLine(quantity: '0.5', price: '0.25', rate: '')!.net, '0.13');
    expect(
      estimateLine(
        quantity: '999999999.999',
        price: '99999.99',
        rate: '0',
      )!.total,
      '99999989999900.00',
    );
    expect(
      estimateLine(quantity: '1,000', price: '1', rate: '0')!.net,
      '1000.00',
    );
    expect(estimateLine(quantity: 'x', price: '1', rate: '0'), isNull);
    expect(estimateLine(quantity: '', price: '1', rate: '0'), isNull);
    expect(
      sumAmounts(['0.10', '0.20', '99999999999999.99']),
      '100000000000000.29',
    );
  });

  test('shows amounts with Indian grouping', () {
    expect(formatAmount('44840.00', 'INR'), '₹44,840.00');
    expect(formatAmount('12345678.90', 'INR'), '₹1,23,45,678.90');
    expect(formatAmount('999.00', 'USD'), 'USD 999.00');
    expect(formatNumber('100000.500'), '1,00,000.5');
    expect(formatNumber('80.000'), '80');
    expect(plainNumber('100'), '100');
  });

  test('checks numbers while typing', () {
    expect(checkDecimal('1,250.50', places: 2), isNull);
    expect(checkDecimal('', places: 2), isNotNull);
    expect(checkDecimal('', places: 2, needed: false), isNull);
    expect(checkDecimal('-1', places: 2), isNotNull);
    expect(checkDecimal('1.234', places: 2), contains('2 decimals'));
  });

  test('says where a wrong value is', () {
    expect(describePath('items.0.unit_price'), 'Line 1, unit price');
    expect(describePath('cost_centre_id'), 'Cost centre');
    expect(words('PENDING_APPROVAL'), 'Pending approval');
  });
}
