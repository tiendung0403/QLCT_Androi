import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../dashboard/controllers/dashboard_controller.dart';
import '../../budgets/controllers/budget_controller.dart';

class TransactionController extends StateNotifier<bool> {
  final Ref ref;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  TransactionController(this.ref) : super(false);

  Future<bool> addTransaction({
    required String categoryId,
    required double amount,
    required String currency,
    required String type,
    required String note,
    required DateTime date,
  }) async {
    state = true;
    try {
      final uid = _auth.currentUser?.uid;
      if (uid == null) return false;

      // Note: In real app, convert amount if currency != VND
      // We will keep it simple here.
      
      await _firestore.collection('transactions').add({
        'userId': uid,
        'categoryId': categoryId,
        'amount': amount,
        'currency': currency,
        'type': type,
        'note': note,
        'date': date.toIso8601String(),
        'createdAt': FieldValue.serverTimestamp(),
      });
      
      state = false;
      ref.read(dashboardProvider.notifier).fetchStatistics();
      ref.read(transactionListProvider.notifier).fetchTransactions();
      ref.read(budgetListProvider.notifier).fetchBudgets();
      return true;
    } catch (e) {
      state = false;
      return false;
    }
  }

  Future<bool> updateTransaction({
    required String id,
    required String categoryId,
    required double amount,
    required String currency,
    required String type,
    required String note,
    required DateTime date,
  }) async {
    state = true;
    try {
      await _firestore.collection('transactions').doc(id).update({
        'categoryId': categoryId,
        'amount': amount,
        'currency': currency,
        'type': type,
        'note': note,
        'date': date.toIso8601String(),
      });
      
      state = false;
      ref.read(dashboardProvider.notifier).fetchStatistics();
      ref.read(transactionListProvider.notifier).fetchTransactions();
      ref.read(budgetListProvider.notifier).fetchBudgets();
      return true;
    } catch (e) {
      state = false;
      return false;
    }
  }
}

final transactionProvider = StateNotifierProvider<TransactionController, bool>((ref) {
  return TransactionController(ref);
});

// Category fetcher
final categoriesProvider = FutureProvider<List<dynamic>>((ref) async {
  final uid = FirebaseAuth.instance.currentUser?.uid;
  if (uid == null) return [];
  
  final snapshot = await FirebaseFirestore.instance
      .collection('categories')
      .where('userId', isEqualTo: uid)
      .get();
      
  return snapshot.docs.map((doc) => {'_id': doc.id, ...doc.data()}).toList();
});

class TransactionListController extends StateNotifier<AsyncValue<List<dynamic>>> {
  final Ref ref;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  TransactionListController(this.ref) : super(const AsyncLoading()) {
    fetchTransactions();
  }

  Future<void> fetchTransactions({int? month, int? year, String? search, String? type}) async {
    state = const AsyncLoading();
    try {
      final uid = _auth.currentUser?.uid;
      if (uid == null) {
        state = const AsyncData([]);
        return;
      }

      Query query = _firestore.collection('transactions').where('userId', isEqualTo: uid);

      if (type != null && type.isNotEmpty) {
        query = query.where('type', isEqualTo: type);
      }

      // We can't do complex search and date filtering easily in Firestore in one query without composite indexes.
      // So we fetch all for the user and filter in memory for simplicity.
      final snapshot = await query.get();
      
      // Fetch categories to populate category field
      final catSnapshot = await _firestore.collection('categories').where('userId', isEqualTo: uid).get();
      final catMap = { for (var doc in catSnapshot.docs) doc.id : {'_id': doc.id, ...doc.data()} };

      List<dynamic> transactions = snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return {
          '_id': doc.id,
          ...data,
          'category': catMap[data['categoryId']] ?? {'name': 'Không rõ', 'icon': 'error', 'color': '#9e9e9e'}
        };
      }).toList();

      // In-memory filtering
      if (month != null && year != null) {
        transactions = transactions.where((t) {
          final date = DateTime.parse(t['date']);
          return date.month == month && date.year == year;
        }).toList();
      }
      
      if (search != null && search.isNotEmpty) {
        final s = search.toLowerCase();
        transactions = transactions.where((t) => (t['note'] as String).toLowerCase().contains(s)).toList();
      }

      // Sort by date descending
      transactions.sort((a, b) => DateTime.parse(b['date']).compareTo(DateTime.parse(a['date'])));

      state = AsyncData(transactions);
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }

  Future<bool> deleteTransaction(String id) async {
    try {
      await _firestore.collection('transactions').doc(id).delete();
      fetchTransactions();
      ref.read(dashboardProvider.notifier).fetchStatistics();
      ref.read(budgetListProvider.notifier).fetchBudgets();
      return true;
    } catch (e) {
      return false;
    }
  }
}

final transactionListProvider = StateNotifierProvider<TransactionListController, AsyncValue<List<dynamic>>>((ref) {
  return TransactionListController(ref);
});
