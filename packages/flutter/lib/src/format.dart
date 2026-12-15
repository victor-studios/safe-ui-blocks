/// Currencies whose minor unit is the unit itself (ISO 4217, no decimals).
const _noDecimals = {
  'BIF', 'CLP', 'DJF', 'GNF', 'ISK', 'JPY', 'KMF', 'KRW', 'PYG', 'RWF', //
  'UGX', 'UYI', 'VND', 'VUV', 'XAF', 'XOF', 'XPF',
};

/// Currencies with three decimals (ISO 4217).
const _threeDecimals = {'BHD', 'IQD', 'JOD', 'KWD', 'LYD', 'OMR', 'TND'};

/// How many decimals the currency's minor unit has: 2 for most, 0 for the
/// yen and similar, 3 for the Kuwaiti dinar and similar.
int minorUnitDigits(String currency) => _noDecimals.contains(currency)
    ? 0
    : _threeDecimals.contains(currency)
    ? 3
    : 2;

/// [amount], given in the currency's minor unit, in the main unit: 1999 with
/// EUR is 19.99, 500 with JPY is 500 and 1500 with KWD is 1.5. Use it to
/// format a price yourself, for example in a `priceBuilder`.
double majorAmount(num amount, String currency) {
  var scale = 1;
  for (var i = 0; i < minorUnitDigits(currency); i++) {
    scale *= 10;
  }
  return amount / scale;
}

/// A price block as text. [amount] is in the currency's minor unit, so 1999
/// with EUR is "19.99 EUR", 1900 with EUR is "19 EUR" and 500 with JPY is
/// "500 JPY". No locale formatting is applied.
String formatPrice(num amount, String currency) {
  final digits = minorUnitDigits(currency);
  if (digits == 0) return '${amount.round()} $currency';
  var scale = 1;
  for (var i = 0; i < digits; i++) {
    scale *= 10;
  }
  final whole = amount.round();
  final text = whole % scale == 0
      ? '${whole ~/ scale}'
      : (whole / scale).toStringAsFixed(digits);
  return '$text $currency';
}
