import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/currency_service.dart';

class AppCurrencyState {
  final String currency;
  final double exchangeRate;
  final bool isLoading;

  AppCurrencyState({
    required this.currency,
    required this.exchangeRate,
    this.isLoading = false,
  });

  AppCurrencyState copyWith({
    String? currency,
    double? exchangeRate,
    bool? isLoading,
  }) {
    return AppCurrencyState(
      currency: currency ?? this.currency,
      exchangeRate: exchangeRate ?? this.exchangeRate,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

class AppCurrencyController extends StateNotifier<AppCurrencyState> {
  final CurrencyService _currencyService = CurrencyService();

  AppCurrencyController() : super(AppCurrencyState(currency: 'VND', exchangeRate: 1.0)) {
    _init();
  }

  Future<void> _init() async {
    state = state.copyWith(isLoading: true);
    final prefs = await SharedPreferences.getInstance();
    final def = prefs.getString('defaultCurrency') ?? 'VND';
    
    await setCurrency(def);
  }

  Future<void> setCurrency(String newCurrency) async {
    if (newCurrency == 'VND') {
      state = state.copyWith(currency: 'VND', exchangeRate: 1.0, isLoading: false);
      return;
    }

    state = state.copyWith(isLoading: true);
    try {
      final rates = await _currencyService.fetchExchangeRates('VND');
      if (rates.containsKey(newCurrency)) {
        final rate = rates[newCurrency] is int ? (rates[newCurrency] as int).toDouble() : rates[newCurrency] as double;
        state = state.copyWith(currency: newCurrency, exchangeRate: rate, isLoading: false);
      } else {
        // Fallback to VND if rate not found
        state = state.copyWith(currency: 'VND', exchangeRate: 1.0, isLoading: false);
      }
    } catch (e) {
      // Fallback
      state = state.copyWith(currency: 'VND', exchangeRate: 1.0, isLoading: false);
    }
  }
}

final appCurrencyProvider = StateNotifierProvider<AppCurrencyController, AppCurrencyState>((ref) {
  return AppCurrencyController();
});
