import 'dart:async';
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

  StreamSubscription? _transactionsSub;
  StreamSubscription? _catsSub;
  
  List<DocumentSnapshot> _transactionDocs = [];
  Map<String, dynamic> _catMap = {};

  int? _month;
  int? _year;
  String? _search;
  String? _type;

  TransactionListController(this.ref) : super(const AsyncLoading()) {
    _initStreams();
  }

  @override
  void dispose() {
    _transactionsSub?.cancel();
    _catsSub?.cancel();
    super.dispose();
  }

  void _initStreams() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      state = const AsyncData([]);
      return;
    }

    _catsSub = _firestore.collection('categories').where('userId', isEqualTo: uid).snapshots().listen((snap) {
      _catMap = { for (var doc in snap.docs) doc.id : {'_id': doc.id, ...doc.data()} };
      _recalculate();
    });

    _transactionsSub = _firestore.collection('transactions').where('userId', isEqualTo: uid).snapshots().listen((snap) {
      _transactionDocs = snap.docs;
      _recalculate();
    });
  }

  void fetchTransactions({int? month, int? year, String? search, String? type}) {
    _month = month;
    _year = year;
    _search = search;
    _type = type;
    _recalculate();
  }

  void _recalculate() {
    try {
      List<dynamic> transactions = _transactionDocs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return {
          '_id': doc.id,
          ...data,
          'category': _catMap[data['categoryId']] ?? {'name': 'Không rõ', 'icon': 'error', 'color': '#9e9e9e'}
        };
      }).toList();

      if (_type != null && _type!.isNotEmpty) {
        transactions = transactions.where((t) => t['type'] == _type).toList();
      }

      if (_month != null && _year != null) {
        transactions = transactions.where((t) {
          final date = DateTime.parse(t['date']);
          return date.month == _month && date.year == _year;
        }).toList();
      }
      
      if (_search != null && _search!.isNotEmpty) {
        final s = _search!.toLowerCase();
        transactions = transactions.where((t) {
          final note = t['note'] as String?;
          return note != null && note.toLowerCase().contains(s);
        }).toList();
      }

      transactions.sort((a, b) => DateTime.parse(b['date']).compareTo(DateTime.parse(a['date'])));
      state = AsyncData(transactions);
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }

  Future<bool> deleteTransaction(String id) async {
    try {
      await _firestore.collection('transactions').doc(id).delete();
      return true;
    } catch (e) {
      return false;
    }
  }
}

final transactionListProvider = StateNotifierProvider<TransactionListController, AsyncValue<List<dynamic>>>((ref) {
  return TransactionListController(ref);
});
