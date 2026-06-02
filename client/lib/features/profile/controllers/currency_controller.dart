import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/services/currency_service.dart';

class CurrencyState {
  final bool isLoading;
  final String? error;
  final double? result;
  final Map<String, dynamic>? rates;
  final String baseCurrency;

  CurrencyState({
    this.isLoading = false,
    this.error,
    this.result,
    this.rates,
    this.baseCurrency = 'USD',
  });

  CurrencyState copyWith({
    bool? isLoading,
    String? error,
    double? result,
    Map<String, dynamic>? rates,
    String? baseCurrency,
  }) {
    return CurrencyState(
      isLoading: isLoading ?? this.isLoading,
      error: error,
      result: result ?? this.result,
      rates: rates ?? this.rates,
      baseCurrency: baseCurrency ?? this.baseCurrency,
    );
  }
}

class CurrencyController extends StateNotifier<CurrencyState> {
  final CurrencyService _currencyService = CurrencyService();

  CurrencyController() : super(CurrencyState());

  Future<void> fetchRates(String baseCurrency) async {
    state = state.copyWith(isLoading: true, error: null, baseCurrency: baseCurrency);
    try {
      final rates = await _currencyService.fetchExchangeRates(baseCurrency);
      state = state.copyWith(isLoading: false, rates: rates);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<Map<String, dynamic>?> fetchRatesForConversion(String baseCurrency) async {
    try {
      return await _currencyService.fetchExchangeRates(baseCurrency);
    } catch (e) {
      return null;
    }
  }

  void convert(double amount, String from, String to) async {
    if (state.rates == null || state.baseCurrency != from) {
      await fetchRates(from);
    }
    
    if (state.error != null) return;
    
    final rates = state.rates!;
    if (rates.containsKey(to)) {
      final rate = rates[to] is int ? (rates[to] as int).toDouble() : rates[to] as double;
      final result = amount * rate;
      state = state.copyWith(result: result);
    } else {
      state = state.copyWith(error: 'Không tìm thấy tỷ giá cho loại tiền này');
    }
  }
}

final currencyProvider = StateNotifierProvider<CurrencyController, CurrencyState>((ref) {
  return CurrencyController();
});
