import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../domain/app_user.dart';
import '../domain/auth_failure.dart';
import '../domain/auth_repository.dart';

class ApiAuthRepository implements AuthRepository {
  ApiAuthRepository({required this.auth, required this.api});

  final FirebaseAuth auth;
  final ApiClient api;

  @override
  Stream<AppUser?> watchUser() {
    return auth.authStateChanges().asyncExpand((user) {
      if (user == null) return Stream<AppUser?>.value(null);
      return api.poll(_readProfile);
    });
  }

  @override
  Future<AppUser?> getCurrentUser() async {
    if (auth.currentUser == null) return null;
    return _readProfile();
  }

  Future<AppUser?> _readProfile() async {
    try {
      return AppUser.fromJson(_object(await api.getJson('/v1/me')));
    } on ApiException catch (error) {
      if (error.statusCode == 404) return null;
      rethrow;
    }
  }

  @override
  Future<void> signIn({required String email, required String password}) async {
    try {
      await auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_messageFor(error.code));
    }
  }

  @override
  Future<void> signInWithDemoStudent() async {
    try {
      final credential = await auth.createUserWithEmailAndPassword(
        email: demoStudentEmail,
        password: demoStudentPassword,
      );
      if (credential.user == null) {
        throw const AuthFailure('The demo account could not be created.');
      }
      await api.postJson('/v1/me', {'name': 'Demo Student'});
    } on FirebaseAuthException catch (error) {
      if (error.code != 'email-already-in-use') {
        throw AuthFailure(_messageFor(error.code));
      }
      await signIn(email: demoStudentEmail, password: demoStudentPassword);
    } on ApiException catch (error) {
      throw AuthFailure(error.message);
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
      credential = await auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_messageFor(error.code));
    }
    if (credential.user == null) {
      throw const AuthFailure(
        'Your account could not be created. Please try again.',
      );
    }
    try {
      await api.postJson('/v1/me', {'name': name.trim()});
    } on ApiException catch (error) {
      throw AuthFailure(
        'Your sign-in account was created, but its profile could not be saved. '
        '${error.message}',
      );
    }
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    try {
      await auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (error) {
      if (error.code == 'user-not-found') return;
      throw AuthFailure(_messageFor(error.code));
    }
  }

  @override
  Future<void> updateProfile({
    required String name,
    required String? photoUrl,
  }) async {
    if (auth.currentUser == null) {
      throw const AuthFailure('Sign in to update your profile.');
    }
    try {
      await api.patchJson('/v1/me', {
        'name': name.trim(),
        'photoUrl': photoUrl?.trim().isEmpty ?? true ? null : photoUrl!.trim(),
      });
    } on ApiException catch (error) {
      throw AuthFailure(error.message);
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await auth.signOut();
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

Map<String, dynamic> _object(Object? value) {
  if (value is Map<String, dynamic>) return value;
  throw const FormatException('The API returned invalid profile data.');
}
