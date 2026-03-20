import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../models/user_model.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();

  User? get currentUser => _auth.currentUser;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  UserModel? get currentUserModel {
    final user = currentUser;
    if (user != null) return UserModel.fromFirebaseUser(user);
    return null;
  }

  Stream<UserModel?> userStream() {
    return _auth.authStateChanges().asyncExpand((user) {
      if (user == null) return Stream.value(null);
      return _db
          .collection('users')
          .doc(user.uid)
          .snapshots()
          .map((snap) {
        if (!snap.exists) return UserModel.fromFirebaseUser(user);
        return UserModel.fromMap(snap.data()!, snap.id);
      });
    });
  }

  Future<UserModel?> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: email, password: password);
      if (cred.user != null) {
        return _fetchOrCreateUser(cred.user!);
      }
      return null;
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    }
  }

  Future<UserModel?> createAccount({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email, password: password);
      if (cred.user != null) {
        await cred.user!.updateDisplayName(name);
        final model = UserModel(
          uid: cred.user!.uid,
          email: email,
          displayName: name,
          walletBalance: 5000.0,
          createdAt: DateTime.now(),
        );
        await _db.collection('users').doc(cred.user!.uid).set(model.toMap());
        return model;
      }
      return null;
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    }
  }

  Future<UserModel?> signInWithGoogle() async {
    try {
      final googleUser = await _googleSignIn.signIn();
      if (googleUser == null) return null;
      final googleAuth = await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );
      final cred = await _auth.signInWithCredential(credential);
      if (cred.user != null) {
        return _fetchOrCreateUser(cred.user!);
      }
      return null;
    } catch (e) {
      throw 'Google Sign-In failed: $e';
    }
  }

  Future<void> updateProfile({
    required String name,
    required String phone,
  }) async {
    final uid = currentUser?.uid;
    if (uid == null) throw 'Not authenticated';
    await currentUser!.updateDisplayName(name);
    await _db.collection('users').doc(uid).update({
      'displayName': name,
      'phone': phone,
    });
  }

  Future<void> signOut() async {
    await Future.wait([_auth.signOut(), _googleSignIn.signOut()]);
  }

  Future<UserModel> _fetchOrCreateUser(User firebaseUser) async {
    final doc = await _db.collection('users').doc(firebaseUser.uid).get();
    if (doc.exists) {
      return UserModel.fromMap(doc.data()!, doc.id);
    }
    final model = UserModel(
      uid: firebaseUser.uid,
      email: firebaseUser.email ?? '',
      displayName: firebaseUser.displayName,
      photoURL: firebaseUser.photoURL,
      walletBalance: 5000.0,
      createdAt: DateTime.now(),
    );
    await _db.collection('users').doc(firebaseUser.uid).set(model.toMap());
    return model;
  }

  String _handleAuthException(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found': return 'No user found with this email.';
      case 'wrong-password': return 'Wrong password provided.';
      case 'email-already-in-use': return 'An account already exists with this email.';
      case 'weak-password': return 'The password is too weak.';
      case 'invalid-email': return 'The email address is invalid.';
      case 'network-request-failed': return 'Network error. Please check your connection.';
      default: return 'Authentication failed: ${e.message}';
    }
  }
}
