import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../controllers/currency_controller.dart';
import '../../../core/providers/app_currency_provider.dart';

class CurrencyConverterScreen extends ConsumerStatefulWidget {
  const CurrencyConverterScreen({super.key});

  @override
  ConsumerState<CurrencyConverterScreen> createState() => _CurrencyConverterScreenState();
}

class _CurrencyConverterScreenState extends ConsumerState<CurrencyConverterScreen> {
  final TextEditingController _amountController = TextEditingController(text: '1');
  String _fromCurrency = 'USD';
  String _toCurrency = 'VND';
  String _defaultCurrency = 'VND';

  final List<String> _currencies = ['USD', 'VND', 'EUR', 'JPY', 'GBP', 'AUD', 'CAD', 'CHF', 'CNY', 'SGD'];

  @override
  void initState() {
    super.initState();
    _loadDefaultCurrency();
  }

  void _loadDefaultCurrency() async {
    final prefs = await SharedPreferences.getInstance();
    final def = prefs.getString('defaultCurrency');
    if (def != null && _currencies.contains(def)) {
      if (mounted) setState(() => _defaultCurrency = def);
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  void _convert() {
    final amount = double.tryParse(_amountController.text) ?? 0;
    if (amount <= 0) return;
    
    ref.read(currencyProvider.notifier).convert(amount, _fromCurrency, _toCurrency);
  }

  @override
  Widget build(BuildContext context) {
    final currencyState = ref.watch(currencyProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Quy đổi Tiền tệ'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Amount Input
            TextField(
              controller: _amountController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'Số tiền cần quy đổi',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                prefixIcon: const Icon(Icons.monetization_on),
              ),
            ),
            const SizedBox(height: 24),
            
            // Currency Selectors (Simplified)
            const Text('Từ loại tiền:', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            _buildSimpleDropdown(_fromCurrency, (val) {
              setState(() => _fromCurrency = val!);
            }),
            
            const SizedBox(height: 16),
            
            Center(
              child: IconButton(
                icon: const Icon(Icons.swap_vert, size: 32),
                color: Theme.of(context).colorScheme.primary,
                onPressed: () {
                  setState(() {
                    final temp = _fromCurrency;
                    _fromCurrency = _toCurrency;
                    _toCurrency = temp;
                  });
                  if (_amountController.text.isNotEmpty) {
                    _convert();
                  }
                },
              ),
            ),
            
            const SizedBox(height: 16),
            
            const Text('Sang loại tiền:', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            _buildSimpleDropdown(_toCurrency, (val) {
              setState(() => _toCurrency = val!);
            }),
            
            const SizedBox(height: 32),
            
            // Convert Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: currencyState.isLoading ? null : _convert,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: currencyState.isLoading
                    ? const SizedBox(
                        height: 24,
                        width: 24,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text(
                        'QUY ĐỔI',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
              ),
            ),
            
            const SizedBox(height: 32),
            
            // Result Display
            if (currencyState.error != null)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Icon(Icons.error_outline, color: Theme.of(context).colorScheme.error),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        currencyState.error!,
                        style: TextStyle(color: Theme.of(context).colorScheme.error),
                      ),
                    ),
                  ],
                ),
              )
            else if (currencyState.result != null)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: isDark ? Colors.grey[800] : Colors.grey[100],
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.3),
                    width: 2,
                  ),
                ),
                child: Column(
                  children: [
                    Text(
                      'Kết quả',
                      style: TextStyle(
                        fontSize: 16,
                        color: isDark ? Colors.grey[400] : Colors.grey[600],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${NumberFormat('#,##0.##').format(double.tryParse(_amountController.text) ?? 0)} $_fromCurrency =',
                      style: const TextStyle(fontSize: 18),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${NumberFormat('#,##0.##').format(currencyState.result)} $_toCurrency',
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
            
            const SizedBox(height: 24),
            const Divider(),
            const SizedBox(height: 16),
            const Text('Cài đặt Tiền tệ Mặc định', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text('Chọn loại tiền tệ sẽ được tự động chọn sẵn mỗi khi bạn thêm một giao dịch mới.', style: TextStyle(color: Colors.grey, fontSize: 12)),
            const SizedBox(height: 16),
            _buildSimpleDropdown(_defaultCurrency, (val) async {
              if (val == null) return;
              setState(() => _defaultCurrency = val);
              final prefs = await SharedPreferences.getInstance();
              await prefs.setString('defaultCurrency', val);
              
              // Cập nhật tỷ giá và đơn vị toàn cục
              ref.read(appCurrencyProvider.notifier).setCurrency(val);

              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Đã cập nhật tiền tệ mặc định thành $val')),
                );
              }
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildSimpleDropdown(String value, ValueChanged<String?> onChanged) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey),
        borderRadius: BorderRadius.circular(16),
      ),
      child: DropdownButton<String>(
        value: value,
        isExpanded: true,
        underline: const SizedBox(),
        items: _currencies.map((c) {
          return DropdownMenuItem(
            value: c,
            child: Text(c, style: const TextStyle(fontWeight: FontWeight.bold)),
          );
        }).toList(),
        onChanged: onChanged,
      ),
    );
  }
}
