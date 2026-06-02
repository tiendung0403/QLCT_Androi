import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../controllers/transaction_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../profile/controllers/currency_controller.dart';
import 'package:intl/intl.dart';

class AddTransactionScreen extends ConsumerStatefulWidget {
  final Map<String, dynamic>? transaction;
  const AddTransactionScreen({super.key, this.transaction});

  @override
  ConsumerState<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends ConsumerState<AddTransactionScreen> {
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  
  bool _isExpense = true;
  String _selectedCurrency = 'VND';
  String? _selectedCategoryId;
  DateTime _selectedDate = DateTime.now();

  final List<String> _currencies = ['VND', 'USD', 'EUR', 'JPY', 'KRW'];

  @override
  void initState() {
    super.initState();
    // Load existing data if editing
    final t = widget.transaction;
    if (t != null) {
      _amountController.text = (t['amount'] ?? '').toString();
      _noteController.text = t['note'] ?? '';
      _isExpense = t['type'] == 'expense';
      _selectedCurrency = t['currency'] ?? 'VND';
      _selectedCategoryId = t['category'] != null ? t['category']['_id'] : null;
      if (t['date'] != null) {
        _selectedDate = DateTime.parse(t['date']);
      }
    } else {
      _loadDefaultCurrency();
    }
  }

  void _loadDefaultCurrency() async {
    final prefs = await SharedPreferences.getInstance();
    final def = prefs.getString('defaultCurrency');
    if (def != null && _currencies.contains(def)) {
      if (mounted) setState(() => _selectedCurrency = def);
    }
  }

  void _submit() async {
    if (_amountController.text.isEmpty || _selectedCategoryId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng nhập số tiền và chọn danh mục')),
      );
      return;
    }

    final amount = double.tryParse(_amountController.text) ?? 0;
    double finalAmount = amount;
    
    // Nếu chọn ngoại tệ, tự động quy đổi ra VND trước khi lưu
    if (_selectedCurrency != 'VND') {
      try {
        final rates = await ref.read(currencyProvider.notifier).fetchRatesForConversion(_selectedCurrency);
        if (rates != null && rates.containsKey('VND')) {
          final rate = rates['VND'] is int ? (rates['VND'] as int).toDouble() : rates['VND'] as double;
          finalAmount = amount * rate;
        } else {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Lỗi tải tỷ giá, không thể quy đổi')));
          return;
        }
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Lỗi mạng khi tải tỷ giá: $e')));
        return;
      }
    }
    
    bool success;
    if (widget.transaction == null) {
      success = await ref.read(transactionProvider.notifier).addTransaction(
        categoryId: _selectedCategoryId!,
        amount: finalAmount,
        currency: 'VND', // Luôn lưu VND vào DB
        type: _isExpense ? 'expense' : 'income',
        note: _noteController.text,
        date: _selectedDate,
      );
    } else {
      success = await ref.read(transactionProvider.notifier).updateTransaction(
        id: widget.transaction!['_id'],
        categoryId: _selectedCategoryId!,
        amount: finalAmount,
        currency: 'VND',
        type: _isExpense ? 'expense' : 'income',
        note: _noteController.text,
        date: _selectedDate,
      );
    }

    if (success) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(widget.transaction == null ? 'Thêm thành công' : 'Cập nhật thành công')));
      Navigator.pop(context);
    } else {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Có lỗi xảy ra, vui lòng thử lại'), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(categoriesProvider);
    final isLoading = ref.watch(transactionProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.transaction == null ? 'Thêm Giao Dịch' : 'Sửa Giao Dịch'),
        backgroundColor: const Color(0xFF6366F1),
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Loại Giao Dịch
            Row(
              children: [
                Expanded(
                  child: RadioListTile<bool>(
                    title: const Text('Chi tiêu'),
                    value: true,
                    groupValue: _isExpense,
                    onChanged: (val) => setState(() => _isExpense = val!),
                    activeColor: Colors.redAccent,
                  ),
                ),
                Expanded(
                  child: RadioListTile<bool>(
                    title: const Text('Thu nhập'),
                    value: false,
                    groupValue: _isExpense,
                    onChanged: (val) => setState(() => _isExpense = val!),
                    activeColor: Colors.green,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            
            // Số tiền & Tiền tệ
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: TextField(
                    controller: _amountController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: 'Số tiền',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      prefixIcon: const Icon(Icons.attach_money),
                    ),
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  flex: 1,
                  child: DropdownButtonFormField<String>(
                    value: _selectedCurrency,
                    decoration: InputDecoration(
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 20),
                    ),
                    items: _currencies.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                    onChanged: (val) => setState(() => _selectedCurrency = val!),
                  ),
                )
              ],
            ),
            if (_selectedCurrency != 'VND')
              const Padding(
                padding: EdgeInsets.only(top: 8.0, left: 12.0),
                child: Text('* Hệ thống sẽ tự động quy đổi số ngoại tệ này ra VNĐ theo tỷ giá thực tế', style: TextStyle(color: Colors.orange, fontSize: 12, fontStyle: FontStyle.italic)),
              ),
            const SizedBox(height: 24),

            // Danh mục
            const Text('Chọn Danh Mục', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            categoriesAsync.when(
              data: (categories) {
                final typeStr = _isExpense ? 'expense' : 'income';
                final filteredCats = categories.where((c) => c['type'] == typeStr).toList();
                if (filteredCats.isEmpty) return const Text('Chưa có danh mục nào cho loại này.');
                
                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    childAspectRatio: 0.8,
                    mainAxisSpacing: 16,
                    crossAxisSpacing: 16,
                  ),
                  itemCount: filteredCats.length,
                  itemBuilder: (context, index) {
                    final cat = filteredCats[index];
                    final isSelected = _selectedCategoryId == cat['_id'];
                    final color = Color(int.parse((cat['color'] ?? '#6366F1').substring(1, 7), radix: 16) + 0xFF000000);
                    
                    return GestureDetector(
                      onTap: () => setState(() => _selectedCategoryId = cat['_id']),
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: isSelected ? color : color.withOpacity(0.1),
                              shape: BoxShape.circle,
                              border: isSelected ? Border.all(color: Colors.white, width: 3) : null,
                              boxShadow: isSelected ? [BoxShadow(color: color.withOpacity(0.4), blurRadius: 8)] : [],
                            ),
                            child: (cat['icon'] != null && cat['icon'].toString().length <= 3 && cat['icon'] != 'default')
                                ? Text(cat['icon'], style: TextStyle(fontSize: 24, color: isSelected ? Colors.white : color))
                                : Icon(
                                    Icons.category,
                                    color: isSelected ? Colors.white : color,
                                  ),
                          ),
                          const SizedBox(height: 8),
                          Text(cat['name'], style: TextStyle(fontSize: 12, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal), textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis),
                        ],
                      ),
                    );
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, stack) => Text('Lỗi tải danh mục: $err'),
            ),
            const SizedBox(height: 24),

            // Ghi chú
            TextField(
              controller: _noteController,
              decoration: InputDecoration(
                labelText: 'Ghi chú (Tùy chọn)',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                prefixIcon: const Icon(Icons.note_alt_outlined),
              ),
              maxLines: 2,
            ),
            const SizedBox(height: 16),
            
            // Ngày giao dịch
            TextField(
              readOnly: true,
              controller: TextEditingController(text: DateFormat('dd/MM/yyyy').format(_selectedDate)),
              decoration: InputDecoration(
                labelText: 'Ngày giao dịch',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                prefixIcon: const Icon(Icons.calendar_today),
              ),
              onTap: () async {
                final date = await showDatePicker(
                  context: context,
                  initialDate: _selectedDate,
                  firstDate: DateTime(2000),
                  lastDate: DateTime(2100),
                );
                if (date != null) {
                  setState(() {
                    _selectedDate = DateTime(date.year, date.month, date.day, _selectedDate.hour, _selectedDate.minute, _selectedDate.second);
                  });
                }
              },
            ),
            const SizedBox(height: 32),
            
            // Nút Lưu
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: isLoading ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF6366F1),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                child: isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : Text(widget.transaction == null ? 'Lưu Giao Dịch' : 'Cập Nhật Giao Dịch', style: const TextStyle(fontSize: 18, color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}
