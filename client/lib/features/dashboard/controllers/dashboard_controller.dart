import 'dart:async';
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

  StreamSubscription? _transactionsSub;
  StreamSubscription? _catsSub;

  List<DocumentSnapshot> _transactionDocs = [];
  Map<String, dynamic> _catMap = {};

  DashboardController() : super(DashboardState()) {
    _initStreams();
  }

  @override
  void dispose() {
    _transactionsSub?.cancel();
    _catsSub?.cancel();
    super.dispose();
  }

  void _initStreams() {
    state = state.copyWith(isLoading: true, error: null);
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      state = state.copyWith(isLoading: false, statistics: null);
      return;
    }

    _catsSub?.cancel();
    _transactionsSub?.cancel();

    _catsSub = _firestore.collection('categories').where('userId', isEqualTo: uid).snapshots().listen((snap) {
      _catMap = { for (var doc in snap.docs) doc.id : {'name': doc['name'], 'color': doc['color']} };
      _recalculate();
    });

    _transactionsSub = _firestore.collection('transactions').where('userId', isEqualTo: uid).snapshots().listen((snap) {
      _transactionDocs = snap.docs;
      _recalculate();
    }, onError: (e) {
      state = state.copyWith(isLoading: false, error: 'Lỗi lấy thống kê: $e');
    });
  }
  
  // Vẫn giữ tên hàm này để phòng trường hợp các chỗ khác như RefreshIndicator gọi tới
  void fetchStatistics() {
    _initStreams();
  }

  void _recalculate() {
    try {
      double totalBalance = 0;
      double currentIncome = 0;
      double currentExpense = 0;
      Map<String, double> expensesByCat = {};
      
      final now = DateTime.now();
      int daysInMonth = DateTime(now.year, now.month + 1, 0).day;
      List<Map<String, dynamic>> dailyExpenses = List.generate(daysInMonth, (index) => {'day': index + 1, 'amount': 0.0});

      for (var doc in _transactionDocs) {
        final data = doc.data() as Map<String, dynamic>;
        final amt = (data['amount'] as num).toDouble();
        
        if (data['type'] == 'income') {
          totalBalance += amt;
        } else {
          totalBalance -= amt;
        }

        if (data.containsKey('date')) {
          final date = DateTime.parse(data['date']);
          if (date.month == now.month && date.year == now.year) {
            if (data['type'] == 'income') {
              currentIncome += amt;
            } else {
              currentExpense += amt;
              final catId = data['categoryId'] as String;
              expensesByCat[catId] = (expensesByCat[catId] ?? 0) + amt;
              dailyExpenses[date.day - 1]['amount'] = (dailyExpenses[date.day - 1]['amount'] as double) + amt;
            }
          }
        }
      }

      List<Map<String, dynamic>> categoryStats = [];
      expensesByCat.forEach((key, value) {
        categoryStats.add({
          '_id': key,
          'total': value,
          'category': _catMap[key] ?? {'name': 'Không rõ', 'color': '#9e9e9e'}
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
