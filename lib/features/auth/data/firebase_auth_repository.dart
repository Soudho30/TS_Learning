import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/config/app_config.dart';
import '../domain/app_user.dart';
import '../domain/auth_failure.dart';
import '../domain/auth_repository.dart';

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({
    required FirebaseAuth auth,
    required FirebaseFirestore firestore,
  }) : this._(auth, firestore);

  FirebaseAuthRepository._(this._auth, this._firestore);

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection('users');

  @override
  Stream<AppUser?> watchUser() {
    return _auth.authStateChanges().asyncExpand((firebaseUser) {
      if (firebaseUser == null) {
        return Stream<AppUser?>.value(null);
      }

      return _users.doc(firebaseUser.uid).snapshots().map((snapshot) {
        if (!snapshot.exists) {
          return null;
        }
        if (snapshot.metadata.hasPendingWrites &&
            snapshot.data()?['createdAt'] == null) {
          return null;
        }
        return AppUser.fromSnapshot(snapshot);
      });
    });
  }

  @override
  Future<AppUser?> getCurrentUser() async {
    final user = _auth.currentUser;
    if (user == null) return null;
    final snapshot = await _users.doc(user.uid).get(
      const GetOptions(source: Source.server),
    );
    return snapshot.exists ? AppUser.fromSnapshot(snapshot) : null;
  }

  @override
  Future<void> signIn({required String email, required String password}) async {
    try {
      await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_messageFor(error.code));
    }
  }

  @override
  Future<void> signInWithDemoStudent() async {
    if (!useFirebaseEmulators) {
      throw const AuthFailure(
        'The demo account is available only with Firebase emulators.',
      );
    }

    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: demoStudentEmail,
        password: demoStudentPassword,
      );
      final user = credential.user;
      if (user == null) {
        throw const AuthFailure(
          'The demo account could not be created. Please try again.',
        );
      }
      await _saveStudentProfile(user, 'Demo Student');
    } on FirebaseAuthException catch (error) {
      if (error.code != 'email-already-in-use') {
        throw AuthFailure(_messageFor(error.code));
      }
      await signIn(email: demoStudentEmail, password: demoStudentPassword);
    }
  }

  @override
  Future<void> registerStudent({
    required String name,
    required String email,
    required String password,
  }) async {
    late final UserCredential credential;
    try {
      credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_messageFor(error.code));
    }

    final user = credential.user;
    if (user == null) {
      throw const AuthFailure(
        'Your account could not be created. Please try again.',
      );
    }
    await _saveStudentProfile(user, name.trim());
  }

  Future<void> _saveStudentProfile(User user, String name) async {
    final userEmail = user.email;
    if (userEmail == null) {
      throw const AuthFailure(
        'Your account was created without an email address. Please contact '
        'support.',
      );
    }

    try {
      await _users.doc(user.uid).set({
        'uid': user.uid,
        'name': name,
        'email': userEmail,
        'role': 'student',
        'photoURL': null,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException {
      throw const AuthFailure(
        'Your sign-in account was created, but its profile could not be saved. '
        'Please sign out and contact support before trying again.',
      );
    }
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (error) {
      if (error.code == 'user-not-found') {
        return;
      }
      throw AuthFailure(_messageFor(error.code));
    }
  }

  @override
  Future<void> updateProfile({
    required String name,
    required String? photoUrl,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw const AuthFailure('Sign in to update your profile.');
    }
    try {
      await _users.doc(user.uid).update({
        'name': name.trim(),
        'photoURL': photoUrl == null || photoUrl.trim().isEmpty
            ? null
            : photoUrl.trim(),
      });
    } on FirebaseException catch (error) {
      throw AuthFailure(_messageFor(error.code));
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_messageFor(error.code));
    }
  }

  String _messageFor(String code) {
    return switch (code) {
      'invalid-email' => 'Enter a valid email address.',
      'user-not-found' ||
      'wrong-password' ||
      'invalid-credential' => 'The email or password is incorrect.',
      'email-already-in-use' => 'An account already exists for this email.',
      'weak-password' => 'Choose a stronger password.',
      'too-many-requests' => 'Too many attempts. Please wait and try again.',
      'network-request-failed' =>
        'Connection failed. Check your internet and try again.',
      'admin-restricted-operation' || 'operation-not-allowed' =>
        'Email/password authentication is disabled for this Firebase project. '
            'Enable it in Firebase Console under Authentication > Sign-in method.',
      _ => 'Authentication failed. Please try again.',
    };
  }
}
