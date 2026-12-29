import 'package:intl/intl.dart';

enum CurrencyStyle {
  rupiah('Rupiah (Rp)', 'Rp'),
  idr('Indonesian Rupiah (IDR)', 'IDR');

  const CurrencyStyle(this.label, this.symbol);
  final String label;
  final String symbol;
}

class CurrencyFormat {
  CurrencyFormat._();

  static CurrencyStyle style = CurrencyStyle.rupiah;

  static NumberFormat get _idr => NumberFormat.currency(
    locale: 'id_ID',
    symbol: style.symbol,
    decimalDigits: 0,
  );

  static void setStyle(CurrencyStyle value) => style = value;

  static String idr(int amount) => _idr.format(amount);

  static String compactIdr(int amount) {
    if (amount.abs() >= 1000000000) {
      return 'Rp${(amount / 1000000000).toStringAsFixed(1)}M';
    }
    if (amount.abs() >= 1000000) {
      return 'Rp${(amount / 1000000).toStringAsFixed(1)}jt';
    }
    if (amount.abs() >= 1000) {
      return 'Rp${(amount / 1000).toStringAsFixed(0)}rb';
    }
    return idr(amount);
  }
}
