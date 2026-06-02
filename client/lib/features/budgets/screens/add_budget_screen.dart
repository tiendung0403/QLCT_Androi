import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../controllers/budget_controller.dart';
import '../../categories/controllers/category_controller.dart';

class AddBudgetScreen extends ConsumerStatefulWidget {
  const AddBudgetScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<AddBudgetScreen> createState() => _AddBudgetScreenState();
}

class _AddBudgetScreenState extends ConsumerState<AddBudgetScreen> {
  final _amountController = TextEditingController();
  String? _selectedCategoryId;
  bool _isLoading = false;

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  void _submit() async {
    if (_amountController.text.isEmpty || _selectedCategoryId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng chọn danh mục và nhập số tiền')),
      );
      return;
    }

    final amount = double.tryParse(_amountController.text) ?? 0;
    if (amount <= 0) return;

    setState(() => _isLoading = true);
    
    final success = await ref.read(budgetListProvider.notifier).setBudget(_selectedCategoryId!, amount);
    
    if (mounted) {
      setState(() => _isLoading = false);
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Thiết lập ngân sách thành công')));
        Navigator.pop(context);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Thiết lập thất bại')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(categoriesManagerProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Thêm Ngân Sách'),
        backgroundColor: const Color(0xFF6366F1),
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _amountController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'Giới hạn ngân sách (VNĐ)',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                prefixIcon: const Icon(Icons.money),
              ),
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 24),
            const Text('Áp dụng cho danh mục (Chi tiêu):', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Expanded(
              child: categoriesAsync.when(
                data: (categories) {
                  final expenseCats = categories.where((c) => c['type'] == 'expense').toList();
                  if (expenseCats.isEmpty) return const Text('Chưa có danh mục chi tiêu nào');
                  
                  return GridView.builder(
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      childAspectRatio: 1,
                      mainAxisSpacing: 16,
                      crossAxisSpacing: 16,
                    ),
                    itemCount: expenseCats.length,
                    itemBuilder: (context, index) {
                      final cat = expenseCats[index];
                      final isSelected = _selectedCategoryId == cat['_id'];
                      final colorStr = cat['color'] ?? '#6366F1';
                      final color = Color(int.parse(colorStr.substring(1, 7), radix: 16) + 0xFF000000);
                      
                      return GestureDetector(
                        onTap: () => setState(() => _selectedCategoryId = cat['_id']),
                        child: Container(
                          decoration: BoxDecoration(
                            color: isSelected ? color.withValues(alpha: 0.2) : Colors.transparent,
                            border: Border.all(color: isSelected ? color : Colors.grey.withValues(alpha: 0.3), width: 2),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              (cat['icon'] != null && cat['icon'].toString().length <= 3 && cat['icon'] != 'default')
                                  ? Text(cat['icon'], style: const TextStyle(fontSize: 32))
                                  : Icon(Icons.category, color: color, size: 32),
                              const SizedBox(height: 8),
                              Text(cat['name'], textAlign: TextAlign.center, style: TextStyle(fontWeight: isSelected ? FontWeight.bold : FontWeight.normal, fontSize: 12)),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, st) => Text('Lỗi: $e'),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _isLoading ? null : _submit,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF6366F1),
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: _isLoading 
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text('LƯU NGÂN SÁCH', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}
