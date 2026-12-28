import 'package:intl/intl.dart';

const currencySymbols = {'TRY': '₺', 'EUR': '€', 'USD': r'$', 'GBP': '£', 'CHF': 'Fr'};

const maxAmountMinor = 100000000000;

final _format = NumberFormat('#,##0.00', 'tr_TR');

/// Formats minor units, e.g. `123450` as `1.234,50 ₺`.
String formatMoney(int minor, String currency) =>
    '${_format.format(minor / 100)} ${currencySymbols[currency] ?? currency}';

/// Text for an editable amount field: no grouping, comma as decimal separator.
String editableAmount(int minor) {
  final cents = minor % 100;
  return cents == 0 ? '${minor ~/ 100}' : '${minor ~/ 100},${cents.toString().padLeft(2, '0')}';
}

/// Parses text such as `1234,5` into hundredths. Returns null when it is not a number.
int? parseHundredths(String text) {
  final match = RegExp(r'^(\d{1,10})(?:,(\d{0,2}))?$').firstMatch(text.trim());
  if (match == null) return null;
  return int.parse(match[1]!) * 100 + int.parse((match[2] ?? '').padRight(2, '0'));
}

/// Checks a Turkish IBAN, including its ISO 7064 check digits.
bool isValidTrIban(String iban) {
  if (!RegExp(r'^TR\d{24}$').hasMatch(iban)) return false;
  final digits = '${iban.substring(4)}2927${iban.substring(2, 4)}';
  return BigInt.parse(digits) % BigInt.from(97) == BigInt.one;
}

/// Groups an IBAN in fours for reading.
String formatIban(String iban) => iban.replaceAllMapped(RegExp('.{4}(?!\$)'), (match) => '${match[0]} ');

String formatRate(double rate) => NumberFormat('#,##0.00##', 'tr_TR').format(rate);
