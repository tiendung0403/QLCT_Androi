import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../controllers/auth_controller.dart';
import '../../dashboard/screens/main_screen.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  void _loginWithGoogle() async {
    final success = await ref.read(authProvider.notifier).signInWithGoogle();
    if (success) {
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const MainScreen()),
      );
    } else {
      final error = ref.read(authProvider).error;
      if (error != null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.account_balance_wallet, size: 90, color: Color(0xFF6366F1)),
                const SizedBox(height: 24),
                const Text(
                  'Quản lý Chi tiêu',
                  style: TextStyle(
                    fontSize: 30, 
                    fontWeight: FontWeight.bold, 
                    color: Color(0xFF0F172A),
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Đăng nhập để đồng bộ và lưu trữ dữ liệu chi tiêu',
                  style: TextStyle(color: Colors.grey, fontSize: 14),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 60),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: OutlinedButton.icon(
                    onPressed: authState.isLoading ? null : _loginWithGoogle,
                    icon: authState.isLoading 
                      ? const SizedBox(
                          width: 20, 
                          height: 20, 
                          child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF6366F1))
                        )
                      : Image.network(
                          'https://developers.google.com/identity/images/g-logo.png',
                          height: 24,
                        ),
                    label: Text(
                      authState.isLoading ? 'Đang đăng nhập...' : 'Đăng nhập bằng Google', 
                      style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    style: OutlinedButton.styleFrom(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      side: BorderSide(color: Colors.grey.shade300, width: 1.5),
                    ),
                  ),
                ),
                const SizedBox(height: 48),
                Text(
                  'Phiên bản 1.0.0',
                  style: TextStyle(color: Colors.grey.shade400, fontSize: 12),
                )
              ],
            ),
          ),
        ),
      ),
    );
  }
}
