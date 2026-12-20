import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ts_learning/core/config/app_config.dart';
import 'package:ts_learning/core/providers/firebase_providers.dart';
import 'package:ts_learning/features/auth/domain/app_user.dart';
import 'package:ts_learning/features/auth/presentation/auth_screens.dart';

void main() {
  testWidgets('teacher sign-in uses a provisioned teacher account', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentAppUserProvider.overrideWith((ref) => Stream.value(null)),
        ],
        child: const MaterialApp(
          home: LoginScreen(portalRole: UserRole.teacher),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Teacher sign in'), findsOneWidget);
    expect(
      find.text('Sign in with your provisioned teacher account.'),
      findsOneWidget,
    );
    expect(find.text('Create account'), findsNothing);
    expect(find.text('Demo student (local emulator)'), findsNothing);
    if (useFirebaseEmulators) {
      expect(find.text('Email: $demoTeacherEmail'), findsOneWidget);
      expect(find.text('Password: $demoTeacherPassword'), findsOneWidget);
      expect(find.text('Sign in as demo teacher'), findsOneWidget);
      expect(find.text('Demo administrator (local emulator)'), findsNothing);
    } else {
      expect(find.text('Demo teacher (local emulator)'), findsNothing);
    }
  });

  testWidgets('administrator sign-in uses a provisioned admin account', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentAppUserProvider.overrideWith((ref) => Stream.value(null)),
        ],
        child: const MaterialApp(
          home: LoginScreen(portalRole: UserRole.admin),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Administrator sign in'), findsOneWidget);
    expect(
      find.text('Sign in with your provisioned administrator account.'),
      findsOneWidget,
    );
    expect(find.text('Create account'), findsNothing);
    expect(find.text('Demo student (local emulator)'), findsNothing);
    if (useFirebaseEmulators) {
      expect(find.text('Email: $demoAdminEmail'), findsOneWidget);
      expect(find.text('Password: $demoAdminPassword'), findsOneWidget);
      expect(find.text('Sign in as demo administrator'), findsOneWidget);
      expect(find.text('Demo teacher (local emulator)'), findsNothing);
    } else {
      expect(find.text('Demo administrator (local emulator)'), findsNothing);
    }
  });
}
