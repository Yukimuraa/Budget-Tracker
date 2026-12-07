import 'package:intl/intl.dart';

/// Supported currencies in Phase 0/1.
/// PHP and USD are always tracked and displayed separately (no conversion).
enum AppCurrency {
  php(code: 'PHP', symbol: '₱', label: 'Philippine Peso'),
  usd(code: 'USD', symbol: r'$', label: 'US Dollar');

  const AppCurrency({
    required this.code,
    required this.symbol,
    required this.label,
  });

  final String code;
  final String symbol;
  final String label;
}

abstract final class CurrencyFormatter {
  static final NumberFormat _decimalFormat = NumberFormat('#,##0.00', 'en_US');
  static final NumberFormat _wholeFormat = NumberFormat('#,##0', 'en_US');

  /// Formats [amount] in [currency] without ever converting or combining currencies.
  static String format(
    double amount,
    AppCurrency currency, {
    bool showDecimals = true,
    bool showSign = false,
    bool masked = false,
  }) {
    if (masked) {
      return '${currency.symbol} ••••••';
    }

    final absValue = amount.abs();
    final formattedNumber = showDecimals
        ? _decimalFormat.format(absValue)
        : _wholeFormat.format(absValue);

    final signPrefix = amount < 0
        ? '-'
        : (showSign && amount > 0 ? '+' : '');

    return '$signPrefix${currency.symbol}$formattedNumber';
  }
}
