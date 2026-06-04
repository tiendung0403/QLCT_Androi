import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class BudgetListController extends StateNotifier<AsyncValue<List<dynamic>>> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  StreamSubscription? _budgetsSub;
  StreamSubscription? _catsSub;
  StreamSubscription? _transSub;

  List<DocumentSnapshot> _budgetsDocs = [];
  Map<String, dynamic> _catMap = {};
  List<DocumentSnapshot> _currentMonthExpenses = [];

  BudgetListController() : super(const AsyncLoading()) {
    fetchBudgets();
  }

  @override
  void dispose() {
    _budgetsSub?.cancel();
    _catsSub?.cancel();
    _transSub?.cancel();
    super.dispose();
  }

  void fetchBudgets() {
    state = const AsyncLoading();
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      state = const AsyncData([]);
      return;
    }

    _budgetsSub?.cancel();
    _catsSub?.cancel();
    _transSub?.cancel();

    _catsSub = _firestore.collection('categories').where('userId', isEqualTo: uid).snapshots().listen((snap) {
      _catMap = { for (var doc in snap.docs) doc.id : {'_id': doc.id, ...doc.data()} };
      _recalculate();
    });

    _budgetsSub = _firestore.collection('budgets').where('userId', isEqualTo: uid).snapshots().listen((snap) {
      _budgetsDocs = snap.docs;
      _recalculate();
    });

    final now = DateTime.now();
    _transSub = _firestore.collection('transactions')
        .where('userId', isEqualTo: uid)
        .where('type', isEqualTo: 'expense')
        .snapshots().listen((snap) {
      _currentMonthExpenses = snap.docs.where((doc) {
        final data = doc.data() as Map<String, dynamic>;
        if (!data.containsKey('date')) return false;
        final date = DateTime.parse(data['date']);
        return date.month == now.month && date.year == now.year;
      }).toList();
      _recalculate();
    });
  }

  void _recalculate() {
    try {
      List<dynamic> budgets = _budgetsDocs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        final categoryId = data['categoryId'];
        
        double spent = 0;
        for (var t in _currentMonthExpenses) {
          final tData = t.data() as Map<String, dynamic>;
          if (tData['categoryId'] == categoryId) {
            spent += (tData['amount'] as num).toDouble();
          }
        }

        return {
          '_id': doc.id,
          ...data,
          'spentAmount': spent,
          'category': _catMap[categoryId] ?? {'name': 'Không rõ', 'icon': 'error', 'color': '#9e9e9e'}
        };
      }).toList();
      
      state = AsyncData(budgets);
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }

  Future<bool> setBudget(String categoryId, double limitAmount) async {
    try {
      final uid = _auth.currentUser?.uid;
      if (uid == null) return false;

      // Upsert budget logic
      final existing = await _firestore.collection('budgets')
          .where('userId', isEqualTo: uid)
          .where('categoryId', isEqualTo: categoryId)
          .get();

      if (existing.docs.isNotEmpty) {
        await _firestore.collection('budgets').doc(existing.docs.first.id).update({
          'limitAmount': limitAmount,
        });
      } else {
        await _firestore.collection('budgets').add({
          'userId': uid,
          'categoryId': categoryId,
          'limitAmount': limitAmount,
          'period': 'monthly',
          'createdAt': FieldValue.serverTimestamp(),
        });
      }

      return true;
    } catch (e) {
      return false;
    }
  }

  Future<bool> deleteBudget(String id) async {
    try {
      await _firestore.collection('budgets').doc(id).delete();
      return true;
    } catch (e) {
      return false;
    }
  }
}

final budgetListProvider = StateNotifierProvider<BudgetListController, AsyncValue<List<dynamic>>>((ref) {
  return BudgetListController();
});
