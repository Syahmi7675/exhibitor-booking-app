import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Stream<User?> get user => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  // Registration with extra fields
  Future<UserCredential> signUp({
    required String email,
    required String password,
    required UserRole role,
    String? username,
    DateTime? birthday,
    String? phone,
  }) async {
    final result = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    final user = result.user!;
    await _firestore.collection('users').doc(user.uid).set({
      'email': email,
      'role': role.name,
      'username': username,
      'birthday': birthday?.toIso8601String(),
      'phone': phone,
      'createdAt': FieldValue.serverTimestamp(),
    });
    return result;
  }

  // Login (unchanged)
  Future<void> signIn(String email, String password) async {
    await _auth.signInWithEmailAndPassword(email: email, password: password);
  }

  // Get user role (unchanged)
  Future<UserRole?> getUserRole(String uid) async {
    final doc = await _firestore.collection('users').doc(uid).get();
    if (doc.exists && doc.data() != null) {
      final roleString = doc.data()!['role'] as String;
      return UserRole.values.firstWhere(
            (e) => e.name == roleString,
        orElse: () => UserRole.exhibitor,
      );
    }
    return null;
  }

  // Get full user data
  Future<AppUser?> getUserData(String uid) async {
    final doc = await _firestore.collection('users').doc(uid).get();
    if (doc.exists) {
      return AppUser.fromMap(uid, doc.data()!);
    }
    return null;
  }

  // Admin: update user profile
  Future<void> updateUserProfile(String uid, Map<String, dynamic> data) async {
    await _firestore.collection('users').doc(uid).update(data);
  }

  // Admin: delete user (from Firestore only; Auth deletion needs cloud function)
  Future<void> deleteUserFirestore(String uid) async {
    await _firestore.collection('users').doc(uid).delete();
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }
}