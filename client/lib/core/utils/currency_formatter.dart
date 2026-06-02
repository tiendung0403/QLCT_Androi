import 'package:intl/intl.dart';
import '../providers/app_currency_provider.dart';

class CurrencyFormatter {
  static String format(double amountInVnd, AppCurrencyState currencyState) {
    final double convertedAmount = amountInVnd * currencyState.exchangeRate;
    
    if (currencyState.currency == 'VND') {
      return NumberFormat.currency(locale: 'vi_VN', symbol: 'đ').format(convertedAmount);
    } else if (currencyState.currency == 'USD') {
      return NumberFormat.currency(locale: 'en_US', symbol: '\$').format(convertedAmount);
    } else if (currencyState.currency == 'EUR') {
      return NumberFormat.currency(locale: 'fr_FR', symbol: '€').format(convertedAmount);
    } else if (currencyState.currency == 'JPY') {
      return NumberFormat.currency(locale: 'ja_JP', symbol: '¥').format(convertedAmount);
    } else if (currencyState.currency == 'GBP') {
      return NumberFormat.currency(locale: 'en_GB', symbol: '£').format(convertedAmount);
    } else if (currencyState.currency == 'CNY') {
      return NumberFormat.currency(locale: 'zh_CN', symbol: '¥').format(convertedAmount);
    } else {
      return '${NumberFormat('#,##0.##').format(convertedAmount)} ${currencyState.currency}';
    }
  }
}
