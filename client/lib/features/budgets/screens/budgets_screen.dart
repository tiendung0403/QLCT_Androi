import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../controllers/budget_controller.dart';
import 'add_budget_screen.dart';
import '../../../core/providers/app_currency_provider.dart';
import '../../../core/utils/currency_formatter.dart';

class BudgetsScreen extends ConsumerWidget {
  const BudgetsScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final budgetsAsync = ref.watch(budgetListProvider);
    final appCurrency = ref.watch(appCurrencyProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ngân Sách Của Tôi'),
        backgroundColor: const Color(0xFF6366F1),
        foregroundColor: Colors.white,
      ),
      body: budgetsAsync.when(
        data: (budgets) {
          if (budgets.isEmpty) {
            return const Center(child: Text('Chưa có ngân sách nào được thiết lập.'));
          }

          return RefreshIndicator(
            onRefresh: () async => ref.read(budgetListProvider.notifier).fetchBudgets(),
            child: ListView.builder(
              padding: const EdgeInsets.all(16.0),
              itemCount: budgets.length,
            itemBuilder: (context, index) {
              final budget = budgets[index];
              final cat = budget['category'];
              if (cat == null) return const SizedBox.shrink();

              final limitAmount = (budget['limitAmount'] ?? 0).toDouble();
              final spentAmount = (budget['spentAmount'] ?? 0).toDouble();
              final percent = limitAmount > 0 ? (spentAmount / limitAmount).clamp(0.0, 1.0) : 0.0;

              final colorStr = cat['color'] ?? '#6366F1';
              final catColor = Color(int.parse(colorStr.substring(1, 7), radix: 16) + 0xFF000000);

              // Đổi màu thanh tiến trình nếu vượt quá
              Color progressColor = catColor;
              if (percent >= 0.9) progressColor = Colors.red;
              else if (percent >= 0.7) progressColor = Colors.orange;

              return Card(
                margin: const EdgeInsets.only(bottom: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                backgroundColor: catColor.withValues(alpha: 0.2),
                                radius: 16,
                                child: (cat['icon'] != null && cat['icon'].toString().length <= 3 && cat['icon'] != 'default')
                                    ? Text(cat['icon'], style: const TextStyle(fontSize: 16))
                                    : Icon(Icons.category, color: catColor, size: 16),
                              ),
                              const SizedBox(width: 8),
                              Text(cat['name'] ?? 'Danh mục', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                            ],
                          ),
                          Row(
                            children: [
                              Text(
                                '${(percent * 100).toStringAsFixed(1)}%',
                                style: TextStyle(fontWeight: FontWeight.bold, color: progressColor),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline, color: Colors.grey, size: 20),
                                onPressed: () async {
                                  final confirm = await showDialog(
                                    context: context,
                                    builder: (_) => AlertDialog(
                                      title: const Text('Xóa ngân sách'),
                                      content: const Text('Bạn có chắc muốn xóa ngân sách này không?'),
                                      actions: [
                                        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Hủy')),
                                        TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Đồng ý', style: TextStyle(color: Colors.red))),
                                      ],
                                    ),
                                  );
                                  if (confirm == true) {
                                    final success = await ref.read(budgetListProvider.notifier).deleteBudget(budget['_id']);
                                    if (success) {
                                      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Xóa ngân sách thành công')));
                                    }
                                  }
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      LinearProgressIndicator(
                        value: percent,
                        backgroundColor: Colors.grey[200],
                        color: progressColor,
                        minHeight: 8,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Đã tiêu: ${CurrencyFormatter.format(spentAmount, appCurrency)}', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                          Text('Giới hạn: ${CurrencyFormatter.format(limitAmount, appCurrency)}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                        ],
                      )
                    ],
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
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AddBudgetScreen()),
          );
        },
        label: const Text('Thêm Ngân Sách', style: TextStyle(color: Colors.white)),
        icon: const Icon(Icons.add, color: Colors.white),
        backgroundColor: const Color(0xFF6366F1),
      ),
    );
  }
}
