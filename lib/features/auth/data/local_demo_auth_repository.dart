import 'dart:async';

import '../../../core/config/app_config.dart';
import '../domain/app_user.dart';
import '../domain/auth_failure.dart';
import '../domain/auth_repository.dart';

class LocalDemoAuthRepository implements AuthRepository {
  AppUser? _currentUser;
  final StreamController<AppUser?> _userController =
      StreamController<AppUser?>.broadcast();

  static final Map<String, ({String password, AppUser user})> _accounts = {
    demoStudentEmail: (
      password: demoStudentPassword,
      user: AppUser(
        uid: 'demo-student',
        name: 'Demo Student',
        email: demoStudentEmail,
        role: UserRole.student,
        photoUrl: null,
        createdAt: DateTime.fromMillisecondsSinceEpoch(0),
      ),
    ),
    demoTeacherEmail: (
      password: demoTeacherPassword,
      user: AppUser(
        uid: 'demo-teacher',
        name: 'Demo Teacher',
        email: demoTeacherEmail,
        role: UserRole.teacher,
        photoUrl: null,
        createdAt: DateTime.fromMillisecondsSinceEpoch(0),
      ),
    ),
    demoAdminEmail: (
      password: demoAdminPassword,
      user: AppUser(
        uid: 'demo-admin',
        name: 'Demo Administrator',
        email: demoAdminEmail,
        role: UserRole.admin,
        photoUrl: null,
        createdAt: DateTime.fromMillisecondsSinceEpoch(0),
      ),
    ),
  };

  @override
  Stream<AppUser?> watchUser() async* {
    yield _currentUser;
    yield* _userController.stream;
  }

  @override
  Future<AppUser?> getCurrentUser() async => _currentUser;

  @override
  Future<void> signIn({required String email, required String password}) async {
    final normalizedEmail = email.trim().toLowerCase();
    final account = _accounts[normalizedEmail];
    if (account == null || account.password != password) {
      throw const AuthFailure('The email or password is incorrect.');
    }
    _currentUser = account.user;
    _userController.add(_currentUser);
  }

  @override
  Future<void> signInWithDemoStudent() async {
    await signIn(email: demoStudentEmail, password: demoStudentPassword);
  }

  @override
  Future<void> registerStudent({
    required String name,
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (password.length < 8) {
      throw const AuthFailure('Choose a password with at least 8 characters.');
    }
    if (_accounts.containsKey(normalizedEmail)) {
      throw const AuthFailure('An account already exists for this email.');
    }
    _currentUser = AppUser(
      uid: 'demo-${DateTime.now().millisecondsSinceEpoch}',
      name: name.trim(),
      email: normalizedEmail,
      role: UserRole.student,
      photoUrl: null,
      createdAt: DateTime.now(),
    );
    _userController.add(_currentUser);
  }

  @override
  Future<void> sendPasswordReset(String email) async {}

  @override
  Future<void> updateProfile({
    required String name,
    required String? photoUrl,
  }) async {
    final current = _currentUser;
    if (current == null) {
      throw const AuthFailure('Sign in to update your profile.');
    }
    _currentUser = AppUser(
      uid: current.uid,
      name: name.trim(),
      email: current.email,
      role: current.role,
      photoUrl: photoUrl?.trim().isEmpty ?? true ? null : photoUrl!.trim(),
      createdAt: current.createdAt,
    );
    _userController.add(_currentUser);
  }

  @override
  Future<void> signOut() async {
    _currentUser = null;
    _userController.add(null);
  }
}
