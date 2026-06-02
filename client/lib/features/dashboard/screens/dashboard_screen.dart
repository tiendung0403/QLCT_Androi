import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../controllers/dashboard_controller.dart';
import '../../auth/controllers/auth_controller.dart';
import 'detailed_statistics_screen.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashboardState = ref.watch(dashboardProvider);
    final userState = ref.watch(authProvider);

    final formatCurrency = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ');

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
    final totalIncome = stats?['totalIncome'] ?? 0;
    final totalExpense = stats?['totalExpense'] ?? 0;
    final balance = stats?['balance'] ?? 0;
    final List categoryStats = stats?['categoryStats'] ?? [];

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: () => ref.read(dashboardProvider.notifier).fetchStatistics(),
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
                      (userState.user?['firstName'] ?? 'U').substring(0, 1).toUpperCase(),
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
                      formatCurrency.format(balance),
                      style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildInOut(Icons.arrow_downward, 'Thu nhập', totalIncome, Colors.greenAccent),
                        _buildInOut(Icons.arrow_upward, 'Chi tiêu', totalExpense, Colors.redAccent),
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

              // Biểu đồ
              const Text('Cơ cấu Chi Tiêu', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
              const SizedBox(height: 16),
              if (totalExpense > 0 && categoryStats.isNotEmpty)
                SizedBox(
                  height: 200,
                  child: PieChart(
                    PieChartData(
                      sectionsSpace: 2,
                      centerSpaceRadius: 60,
                      sections: categoryStats.map<PieChartSectionData>((cat) {
                        final value = (cat['total'] ?? 0).toDouble();
                        final colorStr = cat['color'] ?? '#6366F1';
                        final color = Color(int.parse(colorStr.substring(1, 7), radix: 16) + 0xFF000000);
                        
                        return PieChartSectionData(
                          color: color,
                          value: value,
                          title: '${((value / totalExpense) * 100).toStringAsFixed(1)}%',
                          radius: 30,
                          titleStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
                        );
                      }).toList(),
                    ),
                  ),
                )
              else
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24.0),
                    child: Text('Chưa có dữ liệu chi tiêu', style: TextStyle(color: Colors.grey)),
                  ),
                ),
              
              const SizedBox(height: 32),
              const Text('Giao dịch gần đây', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
              const SizedBox(height: 16),
              // Dummy list for now
              const Center(child: Text('Đang cập nhật danh sách...', style: TextStyle(color: Colors.grey))),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInOut(IconData icon, String label, num amount, Color color) {
    final formatCurrency = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ');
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
            Text(formatCurrency.format(amount), style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
          ],
        )
      ],
    );
  }
}
