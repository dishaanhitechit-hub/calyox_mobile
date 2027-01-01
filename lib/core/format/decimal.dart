/// Amounts and quantities come from the server as text and stay text. A
/// `double` would lose digits. For the estimates shown while typing they are
/// counted in whole ten-thousandths. The figures that count always come from
/// the server.
library;

const _places = 4;
final _one = BigInt.from(10000);
final _cent = BigInt.from(100);
final _hundred = BigInt.from(100);

/// Null if the text is not a number. Commas are allowed: `1,00,000`.
BigInt? _parse(String text) {
  final match = RegExp(
    r'^(\d+)(?:\.(\d{0,4}))?$',
  ).firstMatch(withoutCommas(text));
  if (match == null) return null;
  return BigInt.parse(match[1]! + (match[2] ?? '').padRight(_places, '0'));
}

String _text(BigInt value) {
  final digits = value.toString().padLeft(_places + 1, '0');
  final point = digits.length - _places;
  return '${digits.substring(0, point)}.'
      '${digits.substring(point, point + 2)}';
}

/// Rounds half up to two decimals, like the server.
BigInt _toCents(BigInt value, BigInt divisor) {
  final unit = divisor * _cent;
  return (value * BigInt.two + unit) ~/ (unit * BigInt.two) * _cent;
}

String withoutCommas(String text) => text.replaceAll(',', '').trim();

typedef Estimate = ({String net, String tax, String total});

/// Null while something is missing or is not a number yet.
Estimate? estimateLine({
  required String quantity,
  required String price,
  required String rate,
}) {
  final count = _parse(quantity);
  final each = _parse(price);
  final percent = _parse(rate.trim().isEmpty ? '0' : rate);
  if (count == null || each == null || percent == null) return null;
  final net = _toCents(count * each, _one);
  final tax = _toCents(net * percent, _one * _hundred);
  return (net: _text(net), tax: _text(tax), total: _text(net + tax));
}

String sumAmounts(Iterable<String> amounts) => _text(
  amounts.fold(BigInt.zero, (sum, item) => sum + (_parse(item) ?? BigInt.zero)),
);

bool isZero(String amount) => _parse(amount) == BigInt.zero;

/// `80.000` becomes `80`, and `2.500` becomes `2.5`.
String plainNumber(String amount) =>
    amount.contains('.') ? amount.replaceFirst(RegExp(r'\.?0+$'), '') : amount;

/// Exact, with Indian grouping: `100000.500` becomes `1,00,000.5`.
String formatNumber(String amount) => _group(plainNumber(amount));

/// For example `₹44,840.00`.
String formatAmount(String amount, String currency) =>
    currency == 'INR' ? '₹${_group(amount)}' : '$currency ${_group(amount)}';

String _group(String amount) {
  final parts = amount.split('.');
  final whole = parts.first;
  if (whole.length <= 3) return amount;
  final head = whole
      .substring(0, whole.length - 3)
      .replaceAllMapped(RegExp(r'(\d)(?=(\d\d)+$)'), (match) => '${match[1]},');
  return [
    '$head,${whole.substring(whole.length - 3)}',
    ...parts.skip(1),
  ].join('.');
}

/// Quick feedback while typing. The server decides what is valid.
String? checkDecimal(String? value, {required int places, bool needed = true}) {
  final text = withoutCommas(value ?? '');
  if (text.isEmpty) return needed ? 'Please fill this in.' : null;
  if (!RegExp(r'^\d{1,15}(\.\d+)?$').hasMatch(text)) {
    return 'Enter a number, such as 1250.50.';
  }
  final decimals = text.contains('.') ? text.split('.').last.length : 0;
  return decimals > places ? 'Use at most $places decimals.' : null;
}
