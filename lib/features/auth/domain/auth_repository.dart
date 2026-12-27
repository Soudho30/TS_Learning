import 'app_user.dart';

abstract interface class AuthRepository {
  Stream<AppUser?> watchUser();

  Future<AppUser?> getCurrentUser();

  Future<void> signIn({required String email, required String password});

  Future<void> signInWithDemoStudent();

  Future<void> registerStudent({
    required String name,
    required String email,
    required String password,
  });

  Future<void> sendPasswordReset(String email);

  Future<void> updateProfile({required String name, required String? photoUrl});

  Future<void> signOut();
}
