import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../controllers/dashboard_controller.dart';

class DetailedStatisticsScreen extends ConsumerWidget {
  const DetailedStatisticsScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(dashboardProvider);
    final formatCurrency = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Thống Kê Chi Tiết'),
        backgroundColor: const Color(0xFF6366F1),
        foregroundColor: Colors.white,
      ),
      body: Builder(
        builder: (context) {
          if (statsAsync.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (statsAsync.error != null) {
            return Center(child: Text('Lỗi: ${statsAsync.error}'));
          }
          final data = statsAsync.statistics;
          if (data == null) {
            return const Center(child: Text('Chưa có dữ liệu thống kê tháng này.'));
          }

          final dailyExpenses = data['dailyExpenses'] as List<dynamic>? ?? [];
          
          if (dailyExpenses.isEmpty) {
            return const Center(child: Text('Chưa có dữ liệu thống kê tháng này.'));
          }

          // Calculate max value for Y-axis
          double maxAmount = 0;
          for (var item in dailyExpenses) {
            final amount = (item['amount'] as num).toDouble();
            if (amount > maxAmount) maxAmount = amount;
          }

          return SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Chi tiêu theo từng ngày (Tháng này)',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    height: 300,
                    child: BarChart(
                      BarChartData(
                        alignment: BarChartAlignment.spaceAround,
                        maxY: maxAmount > 0 ? maxAmount * 1.2 : 100000, // Add 20% padding to top
                        barTouchData: BarTouchData(
                          enabled: true,
                          touchTooltipData: BarTouchTooltipData(
                            getTooltipColor: (_) => Colors.blueGrey,
                            getTooltipItem: (group, groupIndex, rod, rodIndex) {
                              return BarTooltipItem(
                                'Ngày ${group.x}\n${formatCurrency.format(rod.toY)}',
                                const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                              );
                            },
                          ),
                        ),
                        titlesData: FlTitlesData(
                          show: true,
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              getTitlesWidget: (value, meta) {
                                // Only show every 5 days to avoid clutter
                                if (value % 5 == 0 || value == 1) {
                                  return Text(value.toInt().toString(), style: const TextStyle(fontSize: 10));
                                }
                                return const Text('');
                              },
                              reservedSize: 28,
                            ),
                          ),
                          leftTitles: AxisTitles(
                            sideTitles: SideTitles(showTitles: false), // Hide Y-axis numbers to save space
                          ),
                          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        ),
                        gridData: FlGridData(
                          show: true,
                          drawVerticalLine: false,
                          horizontalInterval: maxAmount > 0 ? maxAmount / 4 : 25000,
                          getDrawingHorizontalLine: (value) => FlLine(
                            color: Colors.grey.withValues(alpha: 0.2),
                            strokeWidth: 1,
                          ),
                        ),
                        borderData: FlBorderData(show: false),
                        barGroups: dailyExpenses.map((item) {
                          final day = item['day'] as int;
                          final amount = (item['amount'] as num).toDouble();
                          return BarChartGroupData(
                            x: day,
                            barRods: [
                              BarChartRodData(
                                toY: amount,
                                color: amount > (maxAmount * 0.7) ? Colors.redAccent : const Color(0xFF6366F1),
                                width: 8,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ],
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                  const Text(
                    'Phân tích',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  Card(
                    elevation: 1,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        children: [
                          _buildAnalysisRow('Tổng chi tháng này', formatCurrency.format(data['currentMonth']?['expense'] ?? 0), Colors.redAccent),
                          const Divider(),
                          _buildAnalysisRow('Ngày tiêu nhiều nhất', _getHighestSpendingDay(dailyExpenses, formatCurrency), Colors.orange),
                          const Divider(),
                          _buildAnalysisRow('Trung bình mỗi ngày', _getAverageDailySpending(dailyExpenses, data['currentMonth']?['expense'] ?? 0, formatCurrency), Colors.blue),
                        ],
                      ),
                    ),
                  )
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildAnalysisRow(String title, String value, Color valueColor) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: const TextStyle(fontSize: 14, color: Colors.grey)),
          Text(value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: valueColor)),
        ],
      ),
    );
  }

  String _getHighestSpendingDay(List<dynamic> dailyExpenses, NumberFormat format) {
    if (dailyExpenses.isEmpty) return 'Không có';
    var maxItem = dailyExpenses[0];
    for (var item in dailyExpenses) {
      if ((item['amount'] as num) > (maxItem['amount'] as num)) {
        maxItem = item;
      }
    }
    return 'Ngày ${maxItem['day']} (${format.format(maxItem['amount'])})';
  }

  String _getAverageDailySpending(List<dynamic> dailyExpenses, dynamic totalExpense, NumberFormat format) {
    if (dailyExpenses.isEmpty) return '0đ';
    final currentDay = DateTime.now().getDate(); // approximate passed days
    final passedDays = currentDay > 0 ? currentDay : 1; 
    final avg = (totalExpense as num) / passedDays;
    return format.format(avg);
  }
}

extension on DateTime {
  int getDate() {
    return this.day;
  }
}
