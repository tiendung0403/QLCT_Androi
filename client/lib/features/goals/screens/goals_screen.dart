import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../controllers/goal_controller.dart';
import '../../../core/providers/app_currency_provider.dart';
import '../../../core/utils/currency_formatter.dart';

class GoalsScreen extends ConsumerWidget {
  const GoalsScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final goalsAsync = ref.watch(goalProvider);
    final appCurrency = ref.watch(appCurrencyProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mục Tiêu Tiết Kiệm'),
        backgroundColor: const Color(0xFF6366F1),
        foregroundColor: Colors.white,
      ),
      body: goalsAsync.when(
        data: (goals) {
          if (goals.isEmpty) {
            return const Center(child: Text('Bạn chưa có mục tiêu nào.', style: TextStyle(color: Colors.grey)));
          }

          return RefreshIndicator(
            onRefresh: () async => ref.read(goalProvider.notifier).fetchGoals(),
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: goals.length,
            itemBuilder: (context, index) {
              final goal = goals[index];
              final currentAmount = (goal['currentAmount'] as num).toDouble();
              final targetAmount = (goal['targetAmount'] as num).toDouble();
              double progress = currentAmount / targetAmount;
              if (progress > 1.0) progress = 1.0;
              
              final isCompleted = goal['isCompleted'] == true;
              final colorStr = goal['color'] ?? '#6366F1';
              final color = Color(int.parse(colorStr.substring(1, 7), radix: 16) + 0xFF000000);

              return Card(
                margin: const EdgeInsets.only(bottom: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                elevation: 2,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              goal['name'],
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete, color: Colors.redAccent),
                            onPressed: () async {
                              final confirm = await showDialog(
                                context: context,
                                builder: (_) => AlertDialog(
                                  title: const Text('Xóa mục tiêu'),
                                  content: const Text('Bạn có chắc muốn xóa mục tiêu này?'),
                                  actions: [
                                    TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Hủy')),
                                    TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Xóa', style: TextStyle(color: Colors.red))),
                                  ],
                                ),
                              );
                              if (confirm == true) {
                                await ref.read(goalProvider.notifier).deleteGoal(goal['_id']);
                              }
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Hạn chót: ${DateFormat('dd/MM/yyyy').format(DateTime.parse(goal['deadline']))}',
                        style: const TextStyle(color: Colors.grey, fontSize: 12),
                      ),
                      const SizedBox(height: 16),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 12,
                          backgroundColor: Colors.grey[200],
                          valueColor: AlwaysStoppedAnimation<Color>(isCompleted ? Colors.green : color),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(CurrencyFormatter.format(currentAmount, appCurrency), style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
                          Text(CurrencyFormatter.format(targetAmount, appCurrency), style: const TextStyle(color: Colors.grey)),
                        ],
                      ),
                      const SizedBox(height: 16),
                      if (!isCompleted)
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: () => _showAddMoneyDialog(context, ref, goal['_id'], targetAmount - currentAmount),
                            icon: const Icon(Icons.add, color: Colors.white),
                            label: const Text('Gửi Tiền', style: TextStyle(color: Colors.white)),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: color,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                        )
                      else
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            color: Colors.green[50],
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Center(
                            child: Text('Đã hoàn thành! 🎉', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                          ),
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
        error: (err, st) => Center(child: Text('Lỗi: $err')),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showCreateGoalDialog(context, ref),
        backgroundColor: const Color(0xFF6366F1),
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  void _showAddMoneyDialog(BuildContext context, WidgetRef ref, String id, double maxAmount) {
    final amountCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Gửi tiền vào mục tiêu'),
        content: TextField(
          controller: amountCtrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Số tiền (VNĐ)',
            prefixText: 'đ ',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Hủy')),
          ElevatedButton(
            onPressed: () async {
              if (amountCtrl.text.isEmpty) return;
              final amount = double.tryParse(amountCtrl.text) ?? 0;
              if (amount <= 0) return;
              
              final success = await ref.read(goalProvider.notifier).addMoney(id, amount);
              if (success && ctx.mounted) {
                Navigator.pop(ctx);
              }
            },
            child: const Text('Xác nhận'),
          ),
        ],
      ),
    );
  }

  void _showCreateGoalDialog(BuildContext context, WidgetRef ref) {
    final nameCtrl = TextEditingController();
    final targetCtrl = TextEditingController();
    DateTime? selectedDate;
    
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) {
          return AlertDialog(
            title: const Text('Tạo mục tiêu mới'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Tên mục tiêu (VD: Mua xe)')),
                  const SizedBox(height: 12),
                  TextField(controller: targetCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Số tiền mục tiêu (VNĐ)')),
                  const SizedBox(height: 12),
                  ListTile(
                    title: Text(selectedDate == null ? 'Chọn hạn chót' : DateFormat('dd/MM/yyyy').format(selectedDate!)),
                    trailing: const Icon(Icons.calendar_today),
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: DateTime.now().add(const Duration(days: 30)),
                        firstDate: DateTime.now(),
                        lastDate: DateTime(2100),
                      );
                      if (picked != null) setState(() => selectedDate = picked);
                    },
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Hủy')),
              ElevatedButton(
                onPressed: () async {
                  if (nameCtrl.text.isEmpty || targetCtrl.text.isEmpty || selectedDate == null) return;
                  final target = double.tryParse(targetCtrl.text) ?? 0;
                  if (target <= 0) return;
                  
                  final success = await ref.read(goalProvider.notifier).createGoal(nameCtrl.text, target, selectedDate!, '#FF9800');
                  if (success && ctx.mounted) {
                    Navigator.pop(ctx);
                  }
                },
                child: const Text('Tạo'),
              ),
            ],
          );
        }
      ),
    );
  }
}
