import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class CategoryListController extends StateNotifier<AsyncValue<List<dynamic>>> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  CategoryListController() : super(const AsyncLoading()) {
    fetchCategories();
  }

  Future<void> fetchCategories() async {
    state = const AsyncLoading();
    try {
      final uid = _auth.currentUser?.uid;
      if (uid == null) {
        state = const AsyncData([]);
        return;
      }

      final snapshot = await _firestore.collection('categories').where('userId', isEqualTo: uid).get();
      final categories = snapshot.docs.map((doc) => {'_id': doc.id, ...doc.data()}).toList();
      
      state = AsyncData(categories);
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }

  Future<bool> addCategory(String name, String type, String icon, String color) async {
    try {
      final uid = _auth.currentUser?.uid;
      if (uid == null) return false;

      await _firestore.collection('categories').add({
        'userId': uid,
        'name': name,
        'type': type,
        'icon': icon,
        'color': color,
        'isDefault': false,
      });
      fetchCategories();
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<bool> updateCategory(String id, String name, String icon, String color) async {
    try {
      await _firestore.collection('categories').doc(id).update({
        'name': name,
        'icon': icon,
        'color': color,
      });
      fetchCategories();
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<String?> deleteCategory(String id) async {
    try {
      final uid = _auth.currentUser?.uid;
      if (uid == null) return "Chưa đăng nhập";

      // Kiểm tra giao dịch
      final txSnapshot = await _firestore.collection('transactions')
          .where('userId', isEqualTo: uid)
          .where('categoryId', isEqualTo: id)
          .limit(1)
          .get();
          
      if (txSnapshot.docs.isNotEmpty) {
        return "Không thể xóa vì danh mục này đang chứa giao dịch.";
      }

      // Kiểm tra ngân sách
      final budgetSnapshot = await _firestore.collection('budgets')
          .where('userId', isEqualTo: uid)
          .where('categoryId', isEqualTo: id)
          .limit(1)
          .get();
          
      if (budgetSnapshot.docs.isNotEmpty) {
        return "Không thể xóa vì đang có ngân sách liên kết với danh mục này.";
      }

      await _firestore.collection('categories').doc(id).delete();
      fetchCategories();
      return null; // Thành công
    } catch (e) {
      return "Lỗi: $e";
    }
  }
}

final categoriesManagerProvider = StateNotifierProvider<CategoryListController, AsyncValue<List<dynamic>>>((ref) {
  return CategoryListController();
});
