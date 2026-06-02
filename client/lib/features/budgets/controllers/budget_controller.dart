import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class BudgetListController extends StateNotifier<AsyncValue<List<dynamic>>> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  BudgetListController() : super(const AsyncLoading()) {
    fetchBudgets();
  }

  Future<void> fetchBudgets() async {
    state = const AsyncLoading();
    try {
      final uid = _auth.currentUser?.uid;
      if (uid == null) {
        state = const AsyncData([]);
        return;
      }

      // Fetch budgets
      final snapshot = await _firestore.collection('budgets').where('userId', isEqualTo: uid).get();
      
      // Fetch categories map
      final catSnapshot = await _firestore.collection('categories').where('userId', isEqualTo: uid).get();
      final catMap = { for (var doc in catSnapshot.docs) doc.id : {'_id': doc.id, ...doc.data()} };

      // Fetch transactions for current month to calculate spentAmount
      final now = DateTime.now();
      final currentMonthTransactions = await _firestore.collection('transactions')
          .where('userId', isEqualTo: uid)
          .where('type', isEqualTo: 'expense')
          .get();
      
      final currentMonthExpenses = currentMonthTransactions.docs.where((doc) {
        final date = DateTime.parse(doc['date']);
        return date.month == now.month && date.year == now.year;
      }).toList();

      List<dynamic> budgets = snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        final categoryId = data['categoryId'];
        
        // Calculate spent amount
        double spent = 0;
        for (var t in currentMonthExpenses) {
          if (t['categoryId'] == categoryId) {
            spent += (t['amount'] as num).toDouble();
          }
        }

        return {
          '_id': doc.id,
          ...data,
          'spentAmount': spent,
          'category': catMap[categoryId] ?? {'name': 'Không rõ', 'icon': 'error', 'color': '#9e9e9e'}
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

      fetchBudgets();
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<bool> deleteBudget(String id) async {
    try {
      await _firestore.collection('budgets').doc(id).delete();
      fetchBudgets();
      return true;
    } catch (e) {
      return false;
    }
  }
}

final budgetListProvider = StateNotifierProvider<BudgetListController, AsyncValue<List<dynamic>>>((ref) {
  return BudgetListController();
});
