import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../controllers/transaction_controller.dart';
import 'add_transaction_screen.dart';
import '../../../core/providers/app_currency_provider.dart';
import '../../../core/utils/currency_formatter.dart';

class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({super.key});

  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  final TextEditingController _searchController = TextEditingController();
  int? _selectedMonth;
  int? _selectedYear;
  String? _selectedType;
  
  final List<int> _months = List.generate(12, (index) => index + 1);
  final List<int> _years = List.generate(10, (index) => DateTime.now().year - index);

  void _applyFilters() {
    ref.read(transactionListProvider.notifier).fetchTransactions(
      month: _selectedMonth,
      year: _selectedYear,
      search: _searchController.text,
      type: _selectedType,
    );
  }

  @override
  Widget build(BuildContext context) {
    final transactionsAsync = ref.watch(transactionListProvider);
    final appCurrency = ref.watch(appCurrencyProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Lịch Sử Giao Dịch'),
        backgroundColor: const Color(0xFF6366F1),
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          // Filter & Search Section
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.white,
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Tìm kiếm ghi chú...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _searchController.clear();
                        _applyFilters();
                      },
                    ),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
                  ),
                  onSubmitted: (_) => _applyFilters(),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<int?>(
                        isExpanded: true,
                        decoration: InputDecoration(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        hint: const Text('Tháng'),
                        initialValue: _selectedMonth, 
                        key: ValueKey('month_$_selectedMonth'),
                        items: [
                          const DropdownMenuItem(value: null, child: Text('Tất cả')),
                          ..._months.map((m) => DropdownMenuItem(value: m, child: Text('Tháng $m'))),
                        ],
                        onChanged: (val) {
                          setState(() { _selectedMonth = val; if(val != null && _selectedYear == null) _selectedYear = DateTime.now().year; });
                          _applyFilters();
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButtonFormField<int?>(
                        isExpanded: true,
                        decoration: InputDecoration(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        hint: const Text('Năm'),
                        initialValue: _selectedYear,
                        key: ValueKey('year_$_selectedYear'),
                        items: [
                          const DropdownMenuItem(value: null, child: Text('Tất cả')),
                          ..._years.map((y) => DropdownMenuItem(value: y, child: Text(y.toString()))),
                        ],
                        onChanged: (val) {
                          setState(() { _selectedYear = val; if(val != null && _selectedMonth == null) _selectedMonth = DateTime.now().month; });
                          _applyFilters();
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButtonFormField<String?>(
                        isExpanded: true,
                        decoration: InputDecoration(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        hint: const Text('Loại'),
                        initialValue: _selectedType,
                        key: ValueKey('type_$_selectedType'),
                        items: const [
                          DropdownMenuItem(value: null, child: Text('Tất cả')),
                          DropdownMenuItem(value: 'income', child: Text('Thu nhập')),
                          DropdownMenuItem(value: 'expense', child: Text('Chi tiêu')),
                        ],
                        onChanged: (val) {
                          setState(() => _selectedType = val);
                          _applyFilters();
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          
          Expanded(
            child: transactionsAsync.when(
              data: (transactions) {
                if (transactions.isEmpty) {
                  return const Center(child: Text('Không tìm thấy giao dịch nào.', style: TextStyle(color: Colors.grey)));
                }

                return RefreshIndicator(
                  onRefresh: () async => _applyFilters(),
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16.0),
                    itemCount: transactions.length,
                    itemBuilder: (context, index) {
                      final item = transactions[index];
                      final cat = item['category'];
                      final isExpense = item['type'] == 'expense';
                      
                      final colorStr = cat?['color'] ?? '#6366F1';
                      final color = Color(int.parse(colorStr.substring(1, 7), radix: 16) + 0xFF000000);

                      return Dismissible(
                        key: Key(item['_id']),
                        direction: DismissDirection.endToStart,
                        confirmDismiss: (direction) async {
                          return await showDialog(
                            context: context,
                            builder: (BuildContext context) {
                              return AlertDialog(
                                title: const Text("Xác nhận xóa"),
                                content: const Text("Bạn có chắc chắn muốn xóa giao dịch này không? Hành động này sẽ thay đổi số dư của bạn."),
                                actions: <Widget>[
                                  TextButton(
                                    onPressed: () => Navigator.of(context).pop(false),
                                    child: const Text("Hủy"),
                                  ),
                                  TextButton(
                                    onPressed: () => Navigator.of(context).pop(true),
                                    child: const Text("Xóa", style: TextStyle(color: Colors.red)),
                                  ),
                                ],
                              );
                            },
                          );
                        },
                        onDismissed: (direction) async {
                          final success = await ref.read(transactionListProvider.notifier).deleteTransaction(item['_id']);
                          if (success && context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Đã xóa giao dịch')));
                          }
                        },
                        background: Container(
                          decoration: BoxDecoration(
                            color: Colors.red,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          margin: const EdgeInsets.only(bottom: 12),
                          child: const Icon(Icons.delete, color: Colors.white),
                        ),
                        child: Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          elevation: 1,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => AddTransactionScreen(transaction: item),
                                ),
                              ).then((_) => _applyFilters());
                            },
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              leading: CircleAvatar(
                                backgroundColor: color.withValues(alpha: 0.2),
                                child: (cat != null && cat['icon'] != null && cat['icon'].toString().length <= 3 && cat['icon'] != 'default')
                                    ? Text(cat['icon'], style: const TextStyle(fontSize: 20))
                                    : Icon(Icons.category, color: color), 
                              ),
                              title: Text(cat?['name'] ?? 'Không rõ', style: const TextStyle(fontWeight: FontWeight.bold)),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    DateFormat('dd/MM/yyyy HH:mm').format(DateTime.parse(item['date'])),
                                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                                  ),
                                  if (item['note'] != null && item['note'].toString().isNotEmpty)
                                    Text(item['note'], style: const TextStyle(fontSize: 12, fontStyle: FontStyle.italic)),
                                ],
                              ),
                              trailing: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    '${isExpense ? "-" : "+"}${CurrencyFormatter.format((item['amount'] as num).toDouble(), appCurrency)}',
                                    style: TextStyle(
                                      color: isExpense ? Colors.redAccent : Colors.green,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                  if (item['currency'] != 'VND')
                                    Text(
                                      '(${item['originalAmount']} ${item['currency']})',
                                      style: const TextStyle(fontSize: 10, color: Colors.grey),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, stack) => Center(child: Text('Lỗi: $err', style: const TextStyle(color: Colors.red))),
            ),
          ),
        ],
      ),
    );
  }
}
