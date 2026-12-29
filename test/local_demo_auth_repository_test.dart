import 'package:flutter_test/flutter_test.dart';
import 'package:ts_learning/core/config/app_config.dart';
import 'package:ts_learning/features/auth/data/local_demo_auth_repository.dart';
import 'package:ts_learning/features/auth/domain/app_user.dart';
import 'package:ts_learning/features/auth/domain/auth_failure.dart';

void main() {
  test('all demo credentials sign in with the correct role', () async {
    final accounts = [
      (demoStudentEmail, demoStudentPassword, UserRole.student),
      (demoTeacherEmail, demoTeacherPassword, UserRole.teacher),
      (demoAdminEmail, demoAdminPassword, UserRole.admin),
    ];

    for (final account in accounts) {
      final repository = LocalDemoAuthRepository();
      await repository.signIn(email: account.$1, password: account.$2);
      final user = await repository.getCurrentUser();
      expect(user?.role, account.$3);
      expect(user?.email, account.$1);
    }
  });

  test('wrong demo password is rejected', () async {
    final repository = LocalDemoAuthRepository();
    expect(
      () => repository.signIn(
        email: demoStudentEmail,
        password: 'WrongPassword123!',
      ),
      throwsA(isA<AuthFailure>()),
    );
  });
}
