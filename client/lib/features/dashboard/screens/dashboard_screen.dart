import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../controllers/dashboard_controller.dart';
import '../../transactions/controllers/transaction_controller.dart';
import '../../auth/controllers/auth_controller.dart';
import 'detailed_statistics_screen.dart';
import '../../../core/providers/app_currency_provider.dart';
import '../../../core/utils/currency_formatter.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashboardState = ref.watch(dashboardProvider);
    final userState = ref.watch(authProvider);
    final appCurrency = ref.watch(appCurrencyProvider);

    if (dashboardState.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (dashboardState.error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('Lỗi: ${dashboardState.error}', style: const TextStyle(color: Colors.red)),
            ElevatedButton(
              onPressed: () => ref.read(dashboardProvider.notifier).fetchStatistics(),
              child: const Text('Thử lại'),
            )
          ],
        ),
      );
    }

    final stats = dashboardState.statistics;
    final currentMonth = stats?['currentMonth'] as Map<String, dynamic>?;
    final totalIncome = currentMonth?['income'] ?? 0;
    final totalExpense = currentMonth?['expense'] ?? 0;
    final balance = stats?['totalBalance'] ?? 0;

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: () async { ref.read(dashboardProvider.notifier).fetchStatistics(); },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Lời chào
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Chào buổi sáng,', style: TextStyle(color: Colors.grey, fontSize: 14)),
                      Text(
                        userState.user?['firstName'] ?? 'User',
                        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                      ),
                    ],
                  ),
                  CircleAvatar(
                    backgroundColor: const Color(0xFF6366F1).withOpacity(0.2),
                    child: Text(
                      (userState.user?['firstName'] ?? 'U').isNotEmpty 
                          ? (userState.user?['firstName'] ?? 'U').substring(0, 1).toUpperCase()
                          : 'U',
                      style: const TextStyle(color: Color(0xFF6366F1), fontWeight: FontWeight.bold),
                    ),
                  )
                ],
              ),

              const SizedBox(height: 24),

              // Thẻ Tổng quan
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF6366F1), Color(0xFF4F46E5)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(color: const Color(0xFF6366F1).withOpacity(0.4), blurRadius: 12, offset: const Offset(0, 6))
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Tổng Số Dư', style: TextStyle(color: Colors.white70, fontSize: 16)),
                    const SizedBox(height: 8),
                    Text(
                      CurrencyFormatter.format(balance.toDouble(), appCurrency),
                      style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildInOut(Icons.arrow_downward, 'Thu nhập', totalIncome, Colors.greenAccent, appCurrency),
                        _buildInOut(Icons.arrow_upward, 'Chi tiêu', totalExpense, Colors.redAccent, appCurrency),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Center(
                      child: TextButton.icon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const DetailedStatisticsScreen()),
                          );
                        },
                        icon: const Icon(Icons.bar_chart, color: Colors.white),
                        label: const Text('Xem Thống Kê Chi Tiết', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),

              // Đã bỏ phần biểu đồ cơ cấu chi tiêu theo yêu cầu

              
              const SizedBox(height: 32),
              const Text('Giao dịch gần đây', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
              const SizedBox(height: 16),
              // Danh sách giao dịch gần đây
              ref.watch(transactionListProvider).when(
                data: (transactions) {
                  if (transactions.isEmpty) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24.0),
                        child: Text('Chưa có giao dịch nào', style: TextStyle(color: Colors.grey)),
                      ),
                    );
                  }
                  
                  // Lấy tối đa 5 giao dịch gần nhất
                  final recentTransactions = transactions.take(5).toList();
                  
                  return ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: recentTransactions.length,
                    itemBuilder: (context, index) {
                      final item = recentTransactions[index];
                      final cat = item['category'];
                      final isExpense = item['type'] == 'expense';
                      final colorStr = cat?['color'] ?? '#6366F1';
                      final color = Color(int.parse(colorStr.substring(1, 7), radix: 16) + 0xFF000000);
                      
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: BorderSide(color: Colors.grey.shade200),
                        ),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          leading: CircleAvatar(
                            backgroundColor: color.withValues(alpha: 0.2),
                            child: (cat != null && cat['icon'] != null && cat['icon'].toString().length <= 3 && cat['icon'] != 'default')
                                ? Text(cat['icon'], style: const TextStyle(fontSize: 20))
                                : Icon(Icons.category, color: color), 
                          ),
                          title: Text(cat?['name'] ?? 'Không rõ', style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text(
                            DateFormat('dd/MM/yyyy HH:mm').format(DateTime.parse(item['date'])),
                            style: const TextStyle(fontSize: 12, color: Colors.grey),
                          ),
                          trailing: Text(
                            '${isExpense ? "-" : "+"}${CurrencyFormatter.format((item['amount'] as num).toDouble(), appCurrency)}',
                            style: TextStyle(
                              color: isExpense ? Colors.redAccent : Colors.green,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (err, stack) => Center(child: Text('Lỗi: $err', style: const TextStyle(color: Colors.red))),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInOut(IconData icon, String label, num amount, Color color, AppCurrencyState appCurrency) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(12)),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
            Text(CurrencyFormatter.format(amount.toDouble(), appCurrency), style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
          ],
        )
      ],
    );
  }
}
