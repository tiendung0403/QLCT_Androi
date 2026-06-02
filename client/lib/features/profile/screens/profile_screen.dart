import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/controllers/auth_controller.dart';
import '../../auth/screens/login_screen.dart';
import '../../categories/screens/category_manager_screen.dart';
import '../../../core/theme/theme_provider.dart';
import 'currency_converter_screen.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({Key? key}) : super(key: key);

  void _logout(BuildContext context, WidgetRef ref) async {
    await ref.read(authProvider.notifier).logout();
    if (!context.mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  void _editProfile(BuildContext context, WidgetRef ref, dynamic user) {
    final firstCtrl = TextEditingController(text: user?['firstName']);
    final lastCtrl = TextEditingController(text: user?['lastName']);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cập nhật Thông tin'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: lastCtrl, decoration: const InputDecoration(labelText: 'Họ')),
            TextField(controller: firstCtrl, decoration: const InputDecoration(labelText: 'Tên')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Hủy')),
          ElevatedButton(
            onPressed: () async {
              final success = await ref.read(authProvider.notifier).updateProfile(firstCtrl.text, lastCtrl.text);
              if (ctx.mounted) {
                Navigator.pop(ctx);
                if (success) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Cập nhật thông tin thành công.')));
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Cập nhật thất bại. Vui lòng thử lại.')));
                }
              }
            },
            child: const Text('Lưu'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userState = ref.watch(authProvider);
    final user = userState.user;

    final String displayName = '${user?['lastName'] ?? ''} ${user?['firstName'] ?? ''}'.trim();
    final String initialChar = (user?['firstName'] != null && user!['firstName'].isNotEmpty) 
        ? user['firstName'].substring(0, 1).toUpperCase() 
        : 'U';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tài Khoản'),
        backgroundColor: const Color(0xFF6366F1),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 32),
              decoration: const BoxDecoration(
                color: Color(0xFF6366F1),
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(32),
                  bottomRight: Radius.circular(32),
                ),
              ),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 50,
                    backgroundColor: Colors.white,
                    child: Text(
                      initialChar,
                      style: const TextStyle(fontSize: 40, color: Color(0xFF6366F1), fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    displayName.isNotEmpty ? displayName : 'Người Dùng',
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    user?['email'] ?? 'Chưa đăng nhập',
                    style: const TextStyle(fontSize: 14, color: Colors.white70),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                children: [
                  _buildMenuOption(
                    icon: Icons.person_outline,
                    title: 'Chỉnh sửa thông tin',
                    onTap: () => _editProfile(context, ref, user),
                  ),
                  _buildMenuOption(
                    icon: Icons.category_outlined,
                    title: 'Quản lý danh mục',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const CategoryManagerScreen()),
                      );
                    },
                  ),
                  _buildMenuOption(
                    icon: Icons.dark_mode_outlined,
                    title: 'Đổi giao diện (Sáng/Tối)',
                    onTap: () {
                      ref.read(themeProvider.notifier).toggleTheme();
                    },
                  ),
                  _buildMenuOption(
                    icon: Icons.currency_exchange,
                    title: 'Quy đổi ngoại tệ',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const CurrencyConverterScreen()),
                      );
                    },
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton.icon(
                      onPressed: () => _logout(context, ref),
                      icon: const Icon(Icons.logout, color: Colors.white),
                      label: const Text('Đăng Xuất', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.redAccent,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuOption({required IconData icon, required String title, required VoidCallback onTap}) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey.withValues(alpha: 0.2)),
      ),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: const Color(0xFF6366F1).withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: const Color(0xFF6366F1)),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
        onTap: onTap,
      ),
    );
  }
}
