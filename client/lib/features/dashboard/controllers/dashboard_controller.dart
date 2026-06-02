import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class DashboardState {
  final bool isLoading;
  final Map<String, dynamic>? statistics;
  final String? error;

  DashboardState({this.isLoading = false, this.statistics, this.error});

  DashboardState copyWith({bool? isLoading, Map<String, dynamic>? statistics, String? error}) {
    return DashboardState(
      isLoading: isLoading ?? this.isLoading,
      statistics: statistics ?? this.statistics,
      error: error,
    );
  }
}

class DashboardController extends StateNotifier<DashboardState> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  DashboardController() : super(DashboardState()) {
    fetchStatistics();
  }

  Future<void> fetchStatistics() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final uid = _auth.currentUser?.uid;
      if (uid == null) {
        state = state.copyWith(isLoading: false, statistics: null);
        return;
      }

      // Fetch all transactions to calculate all-time balance
      final allSnapshot = await _firestore.collection('transactions').where('userId', isEqualTo: uid).get();
      
      double totalBalance = 0;
      for (var doc in allSnapshot.docs) {
        final amt = (doc['amount'] as num).toDouble();
        if (doc['type'] == 'income') {
          totalBalance += amt;
        } else {
          totalBalance -= amt;
        }
      }

      // Current month calculations
      final now = DateTime.now();
      double currentIncome = 0;
      double currentExpense = 0;
      Map<String, double> expensesByCat = {};
      
      // Calculate days in current month
      int daysInMonth = DateTime(now.year, now.month + 1, 0).day;
      List<Map<String, dynamic>> dailyExpenses = List.generate(daysInMonth, (index) => {'day': index + 1, 'amount': 0.0});

      for (var doc in allSnapshot.docs) {
        final date = DateTime.parse(doc['date']);
        if (date.month == now.month && date.year == now.year) {
          final amt = (doc['amount'] as num).toDouble();
          if (doc['type'] == 'income') {
            currentIncome += amt;
          } else {
            currentExpense += amt;
            // Aggregate by category
            final catId = doc['categoryId'] as String;
            expensesByCat[catId] = (expensesByCat[catId] ?? 0) + amt;
            
            // Aggregate by day
            dailyExpenses[date.day - 1]['amount'] = (dailyExpenses[date.day - 1]['amount'] as double) + amt;
          }
        }
      }

      // Fetch categories to populate expensesByCategory
      final catSnapshot = await _firestore.collection('categories').where('userId', isEqualTo: uid).get();
      final catMap = { for (var doc in catSnapshot.docs) doc.id : {'name': doc['name'], 'color': doc['color']} };

      List<Map<String, dynamic>> categoryStats = [];
      expensesByCat.forEach((key, value) {
        categoryStats.add({
          '_id': key,
          'total': value,
          'category': catMap[key] ?? {'name': 'Không rõ', 'color': '#9e9e9e'}
        });
      });

      state = state.copyWith(
        isLoading: false,
        statistics: {
          'totalBalance': totalBalance,
          'currentMonth': {
            'income': currentIncome,
            'expense': currentExpense,
          },
          'expensesByCategory': categoryStats,
          'dailyExpenses': dailyExpenses,
        },
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Lỗi lấy thống kê: $e',
      );
    }
  }
}

final dashboardProvider = StateNotifierProvider<DashboardController, DashboardState>((ref) {
  return DashboardController();
});
