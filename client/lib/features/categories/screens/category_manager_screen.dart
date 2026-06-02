import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../controllers/category_controller.dart';

class CategoryManagerScreen extends ConsumerWidget {
  const CategoryManagerScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categoriesAsync = ref.watch(categoriesManagerProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Quản lý Danh mục'),
        backgroundColor: const Color(0xFF6366F1),
        foregroundColor: Colors.white,
      ),
      body: categoriesAsync.when(
        data: (categories) {
          final defaultCats = categories.where((c) => c['isDefault'] == true).toList();
          final customCats = categories.where((c) => c['isDefault'] == false).toList();

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text('Danh mục Tùy chỉnh (Của bạn)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              const SizedBox(height: 8),
              if (customCats.isEmpty)
                const Text('Bạn chưa tạo danh mục nào.', style: TextStyle(color: Colors.grey)),
              ...customCats.map((cat) => _buildCategoryItem(context, ref, cat, isCustom: true)).toList(),
              
              const SizedBox(height: 24),
              const Text('Danh mục Mặc định', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              const SizedBox(height: 8),
              ...defaultCats.map((cat) => _buildCategoryItem(context, ref, cat, isCustom: false)).toList(),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, st) => Center(child: Text('Lỗi: $err')),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddEditDialog(context, ref, null),
        backgroundColor: const Color(0xFF6366F1),
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  Widget _buildCategoryItem(BuildContext context, WidgetRef ref, dynamic cat, {required bool isCustom}) {
    final colorStr = cat['color'] ?? '#6366F1';
    final color = Color(int.parse(colorStr.substring(1, 7), radix: 16) + 0xFF000000);
    final isExpense = cat['type'] == 'expense';

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.2),
          child: (cat['icon'] != null && cat['icon'].toString().length <= 3 && cat['icon'] != 'default')
              ? Text(cat['icon'], style: const TextStyle(fontSize: 20))
              : Icon(Icons.category, color: color),
        ),
        title: Text(cat['name'], style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(isExpense ? 'Chi tiêu' : 'Thu nhập', style: TextStyle(color: isExpense ? Colors.red : Colors.green)),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.edit, color: Colors.blue),
              onPressed: () => _showAddEditDialog(context, ref, cat),
            ),
            if (isCustom)
              IconButton(
                icon: const Icon(Icons.delete, color: Colors.red),
                onPressed: () => _confirmDelete(context, ref, cat),
              )
            else
              const Icon(Icons.lock_outline, color: Colors.grey),
          ],
        ),
      ),
    );
  }

  void _showAddEditDialog(BuildContext context, WidgetRef ref, dynamic cat) {
    final isEdit = cat != null;
    final nameCtrl = TextEditingController(text: isEdit ? cat['name'] : '');
    final iconCtrl = TextEditingController(text: isEdit ? ((cat['icon'] == null || cat['icon'].toString().length > 3) ? '🌟' : cat['icon']) : '🌟');
    bool isExpense = isEdit ? cat['type'] == 'expense' : true;
    
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) {
          return AlertDialog(
            title: Text(isEdit ? 'Sửa Danh mục' : 'Thêm Danh mục mới'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Tên danh mục'),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: iconCtrl,
                  maxLength: 2,
                  decoration: const InputDecoration(labelText: 'Biểu tượng (Icon / Emoji từ bàn phím)'),
                  style: const TextStyle(fontSize: 24),
                ),
                const SizedBox(height: 16),
                if (!isEdit)
                  Row(
                    children: [
                      Expanded(
                        child: RadioListTile<bool>(
                          title: const Text('Chi tiêu'),
                          value: true,
                          groupValue: isExpense,
                          onChanged: (v) => setState(() => isExpense = v!),
                        ),
                      ),
                      Expanded(
                        child: RadioListTile<bool>(
                          title: const Text('Thu nhập'),
                          value: false,
                          groupValue: isExpense,
                          onChanged: (v) => setState(() => isExpense = v!),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Hủy')),
              ElevatedButton(
                onPressed: () async {
                  if (nameCtrl.text.isEmpty) return;
                  bool success = false;
                  if (isEdit) {
                    success = await ref.read(categoriesManagerProvider.notifier).updateCategory(
                      cat['_id'], nameCtrl.text, iconCtrl.text, cat['color'] ?? '#6366F1'
                    );
                  } else {
                    success = await ref.read(categoriesManagerProvider.notifier).addCategory(
                      nameCtrl.text, isExpense ? 'expense' : 'income', iconCtrl.text, '#6366F1'
                    );
                  }
                  if (success) {
                    if (ctx.mounted) Navigator.pop(ctx);
                  }
                },
                child: const Text('Lưu'),
              ),
            ],
          );
        }
      ),
    );
  }

  void _confirmDelete(BuildContext context, WidgetRef ref, dynamic cat) async {
    final confirm = await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Xóa danh mục'),
        content: Text('Bạn có chắc muốn xóa danh mục "${cat['name']}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Hủy')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Xóa', style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (confirm == true) {
      final errorMsg = await ref.read(categoriesManagerProvider.notifier).deleteCategory(cat['_id']);
      if (errorMsg != null && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(errorMsg), backgroundColor: Colors.red),
        );
      } else if (errorMsg == null && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Xóa danh mục thành công'), backgroundColor: Colors.green),
        );
      }
    }
  }
}
