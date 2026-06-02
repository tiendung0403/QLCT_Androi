import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthState {
  final bool isLoading;
  final bool isAuthenticated;
  final Map<String, dynamic>? user;
  final String? error;

  AuthState({
    this.isLoading = false,
    this.isAuthenticated = false,
    this.user,
    this.error,
  });

  AuthState copyWith({
    bool? isLoading,
    bool? isAuthenticated,
    Map<String, dynamic>? user,
    String? error,
  }) {
    return AuthState(
      isLoading: isLoading ?? this.isLoading,
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      user: user ?? this.user,
      error: error,
    );
  }
}

class AuthController extends StateNotifier<AuthState> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  AuthController() : super(AuthState(isLoading: true)) {
    _auth.authStateChanges().listen((User? user) {
      if (user == null) {
        state = state.copyWith(isLoading: false, isAuthenticated: false, user: null);
      } else {
        _fetchUserData(user.uid);
      }
    });
  }

  Future<void> _fetchUserData(String uid) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      if (doc.exists) {
        state = state.copyWith(
          isLoading: false,
          isAuthenticated: true,
          user: {
            '_id': uid,
            'email': doc.data()?['email'] ?? '',
            'firstName': doc.data()?['firstName'] ?? '',
            'lastName': doc.data()?['lastName'] ?? '',
          },
        );
      } else {
        state = state.copyWith(
          isLoading: false,
          isAuthenticated: true,
          user: {
            '_id': uid,
            'email': _auth.currentUser?.email ?? '',
            'firstName': '',
            'lastName': '',
          },
        );
      }
      
      // Tự động kiểm tra và bơm danh mục mặc định nếu chưa có (kể cả khi khởi động lại app)
      await seedDefaultCategoriesForUid(uid);
    } catch (e) {

      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<bool> signInWithGoogle() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final GoogleSignIn googleSignIn = GoogleSignIn();
      final GoogleSignInAccount? googleUser = await googleSignIn.signIn();
      
      if (googleUser == null) {
        state = state.copyWith(isLoading: false);
        return false;
      }

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      final AuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final userCredential = await _auth.signInWithCredential(credential);
      final uid = userCredential.user!.uid;

      // Check if user exists in Firestore
      final userDoc = await _firestore.collection('users').doc(uid).get();
      if (!userDoc.exists) {
        final displayName = userCredential.user!.displayName ?? '';
        final nameParts = displayName.split(' ');
        final firstName = nameParts.isNotEmpty ? nameParts.last : '';
        final lastName = nameParts.length > 1 ? nameParts.sublist(0, nameParts.length - 1).join(' ') : '';
        
        await _firestore.collection('users').doc(uid).set({
          'email': userCredential.user!.email,
          'firstName': firstName,
          'lastName': lastName,
          'photoUrl': userCredential.user!.photoURL,
          'createdAt': FieldValue.serverTimestamp(),
        });
        
        // Seed default categories
        await seedDefaultCategoriesForUid(uid);
      }

      return true;
    } on FirebaseAuthException catch (e) {
      state = state.copyWith(isLoading: false, error: e.message ?? 'Lỗi đăng nhập Google');
      return false;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: 'Đã xảy ra lỗi: $e');
      return false;
    }
  }

  Future<void> logout() async {
    await _auth.signOut();
    final GoogleSignIn googleSignIn = GoogleSignIn();
    if (await googleSignIn.isSignedIn()) {
      await googleSignIn.signOut();
    }
  }

  Future<bool> updateProfile(String firstName, String lastName) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return false;
    try {
      await _firestore.collection('users').doc(uid).update({
        'firstName': firstName,
        'lastName': lastName,
      });
      // Update local state
      if (state.user != null) {
        final updatedUser = Map<String, dynamic>.from(state.user!);
        updatedUser['firstName'] = firstName;
        updatedUser['lastName'] = lastName;
        state = state.copyWith(user: updatedUser);
      }
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<void> seedDefaultCategoriesForUid(String uid) async {
    final defaultCategories = [
      {'name': 'Ăn uống', 'type': 'expense', 'icon': '🍽️', 'color': '#FF5252'},
      {'name': 'Di chuyển', 'type': 'expense', 'icon': '🚗', 'color': '#448AFF'},
      {'name': 'Tiền xăng', 'type': 'expense', 'icon': '⛽', 'color': '#03A9F4'},
      {'name': 'Gửi xe', 'type': 'expense', 'icon': '🅿️', 'color': '#607D8B'},
      {'name': 'Mua sắm', 'type': 'expense', 'icon': '🛍️', 'color': '#FF4081'},
      {'name': 'Điện thoại', 'type': 'expense', 'icon': '📱', 'color': '#00BCD4'},
      {'name': 'Tiền điện', 'type': 'expense', 'icon': '⚡', 'color': '#FFC107'},
      {'name': 'Tiền nước', 'type': 'expense', 'icon': '💧', 'color': '#00ACC1'},
      {'name': 'Trà sữa', 'type': 'expense', 'icon': '🧋', 'color': '#8D6E63'},
      {'name': 'Cà phê', 'type': 'expense', 'icon': '☕', 'color': '#795548'},
      {'name': 'Giải trí', 'type': 'expense', 'icon': '🎬', 'color': '#9C27B0'},
      {'name': 'Sức khỏe', 'type': 'expense', 'icon': '🏥', 'color': '#E91E63'},
      {'name': 'Giáo dục', 'type': 'expense', 'icon': '📚', 'color': '#3F51B5'},
      {'name': 'Tiền lương', 'type': 'income', 'icon': '💰', 'color': '#4CAF50'},
      {'name': 'Tiền thưởng', 'type': 'income', 'icon': '🎁', 'color': '#8BC34A'},
      {'name': 'Đầu tư', 'type': 'income', 'icon': '📈', 'color': '#009688'},
    ];

    // Tránh trùng lặp category mặc định
    final existing = await _firestore.collection('categories').where('userId', isEqualTo: uid).get();
    if (existing.docs.isNotEmpty) return;

    final batch = _firestore.batch();
    for (var cat in defaultCategories) {
      final docRef = _firestore.collection('categories').doc();
      batch.set(docRef, {
        'userId': uid,
        'name': cat['name'],
        'type': cat['type'],
        'icon': cat['icon'],
        'color': cat['color'],
        'isDefault': true,
      });
    }
    await batch.commit();
  }
}

final authProvider = StateNotifierProvider<AuthController, AuthState>((ref) {
  return AuthController();
});

