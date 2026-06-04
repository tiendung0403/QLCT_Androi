import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class GoalController extends StateNotifier<AsyncValue<List<dynamic>>> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  StreamSubscription<QuerySnapshot>? _goalsSubscription;

  GoalController() : super(const AsyncLoading()) {
    fetchGoals();
  }

  @override
  void dispose() {
    _goalsSubscription?.cancel();
    super.dispose();
  }

  void fetchGoals() {
    state = const AsyncLoading();
    try {
      final uid = _auth.currentUser?.uid;
      if (uid == null) {
        state = const AsyncData([]);
        return;
      }

      _goalsSubscription?.cancel();
      _goalsSubscription = _firestore.collection('goals').where('userId', isEqualTo: uid).snapshots().listen((snapshot) {
        final goals = snapshot.docs.map((doc) => {'_id': doc.id, ...doc.data()}).toList();
        
        // Sort by createdAt descending
        goals.sort((a, b) {
          if (a['createdAt'] == null) return 1;
          if (b['createdAt'] == null) return -1;
          return (b['createdAt'] as Timestamp).compareTo(a['createdAt'] as Timestamp);
        });

        state = AsyncData(goals);
      }, onError: (e, st) {
        state = AsyncError(e, st);
      });
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }

  Future<bool> createGoal(String name, double targetAmount, DateTime deadline, String color) async {
    try {
      final uid = _auth.currentUser?.uid;
      if (uid == null) return false;

      await _firestore.collection('goals').add({
        'userId': uid,
        'name': name,
        'targetAmount': targetAmount,
        'currentAmount': 0,
        'deadline': deadline.toIso8601String(),
        'color': color,
        'isCompleted': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
      
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<bool> addMoney(String id, double amount) async {
    try {
      final docRef = _firestore.collection('goals').doc(id);
      
      await _firestore.runTransaction((transaction) async {
        final snapshot = await transaction.get(docRef);
        if (!snapshot.exists) throw Exception("Goal not found");
        
        final data = snapshot.data()!;
        double newAmount = (data['currentAmount'] as num).toDouble() + amount;
        double targetAmount = (data['targetAmount'] as num).toDouble();
        
        bool isCompleted = newAmount >= targetAmount;
        
        transaction.update(docRef, {
          'currentAmount': newAmount,
          'isCompleted': isCompleted,
        });
      });
      
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<bool> deleteGoal(String id) async {
    try {
      await _firestore.collection('goals').doc(id).delete();
      return true;
    } catch (e) {
      return false;
    }
  }
}

final goalProvider = StateNotifierProvider<GoalController, AsyncValue<List<dynamic>>>((ref) {
  return GoalController();
});
