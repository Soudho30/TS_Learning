import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/auth/domain/app_user.dart';
import '../../features/auth/domain/auth_repository.dart';
import '../../features/auth/presentation/auth_screens.dart';
import '../../features/auth/presentation/profile_screen.dart';
import '../../features/auth/presentation/welcome_screen.dart';
import '../../features/courses/presentation/course_catalog_screen.dart';
import '../../features/courses/presentation/course_detail_screen.dart';
import '../../features/courses/presentation/course_editor_screen.dart';
import '../../features/courses/presentation/teacher_lessons_screen.dart';
import '../../features/enrollment/presentation/my_courses_screen.dart';
import '../../features/home/presentation/dashboard_screen.dart';
import '../../features/notifications/presentation/notifications_screen.dart';
import '../../features/exams/presentation/course_exams_screen.dart';
import '../../features/exams/presentation/teacher_exams_screen.dart';
import '../../features/live/presentation/live_stream_screen.dart';
import '../../features/admin/presentation/admin_screen.dart';

class AuthRouterRefresh extends ChangeNotifier {
  AuthRouterRefresh({required AuthRepository authRepository}) {
    _authSubscription = authRepository.watchUser().listen((_) {
      notifyListeners();
    });
  }

  StreamSubscription<AppUser?>? _authSubscription;

  @override
  void dispose() {
    final subscription = _authSubscription;
    if (subscription != null) unawaited(subscription.cancel());
    super.dispose();
  }
}

GoRouter createAppRouter({
  required AuthRepository authRepository,
  required void Function(void Function()) onDispose,
}) {
  final refresh = AuthRouterRefresh(authRepository: authRepository);

  final router = GoRouter(
    initialLocation: '/welcome',
    refreshListenable: refresh,
    redirect: (context, state) async {
      final path = state.matchedLocation;
      const publicRoutes = {
        '/welcome',
        '/login',
        '/register',
        '/forgot-password',
        '/teacher/login',
        '/admin/login',
      };

      final profile = await authRepository.getCurrentUser();
      if (profile == null) {
        return publicRoutes.contains(path) ? null : '/welcome';
      }
      if (path == '/profile-recovery') return null;
      final home = switch (profile.role) {
        UserRole.student => '/student',
        UserRole.teacher => '/teacher',
        UserRole.admin => '/admin',
      };

      if (path == '/teacher/login' && profile.role != UserRole.teacher) {
        return null;
      }
      if (path == '/admin/login' && profile.role != UserRole.admin) {
        return null;
      }

      if (publicRoutes.contains(path) || path == '/') return home;
      if (path != home && !path.startsWith('$home/')) return home;
      return null;
    },
    routes: [
      GoRoute(
        path: '/',
        redirect: (context, state) async {
          final profile = await authRepository.getCurrentUser();
          if (profile == null) return '/welcome';
          return switch (profile.role) {
            UserRole.student => '/student',
            UserRole.teacher => '/teacher',
            UserRole.admin => '/admin',
          };
        },
      ),
      GoRoute(
        path: '/welcome',
        builder: (context, state) => const WelcomeScreen(),
      ),
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(
        path: '/teacher/login',
        builder: (context, state) =>
            const LoginScreen(portalRole: UserRole.teacher),
      ),
      GoRoute(
        path: '/admin/login',
        builder: (context, state) =>
            const LoginScreen(portalRole: UserRole.admin),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/forgot-password',
        builder: (context, state) => const PasswordResetScreen(),
      ),
      GoRoute(
        path: '/profile-recovery',
        builder: (context, state) => const ProfileRecoveryScreen(),
      ),
      GoRoute(
        path: '/student',
        builder: (context, state) => const StudentDashboardScreen(),
      ),
      GoRoute(
        path: '/student/profile',
        builder: (context, state) => const ProfileScreen(),
      ),
      GoRoute(
        path: '/student/courses',
        builder: (context, state) =>
            const CourseCatalogScreen(teacherMode: false),
      ),
      GoRoute(
        path: '/student/my-courses',
        builder: (context, state) => const MyCoursesScreen(),
      ),
      GoRoute(
        path: '/student/notifications',
        builder: (context, state) => const NotificationsScreen(),
      ),
      GoRoute(
        path: '/student/live',
        builder: (context, state) => const LiveStreamScreen(),
      ),
      GoRoute(
        path: '/student/courses/:courseId/exams',
        builder: (context, state) =>
            CourseExamsScreen(courseId: state.pathParameters['courseId']!),
      ),
      GoRoute(
        path: '/student/courses/:courseId',
        builder: (context, state) => CourseDetailScreen(
          courseId: state.pathParameters['courseId']!,
          teacherMode: false,
        ),
      ),
      GoRoute(
        path: '/teacher',
        builder: (context, state) => const TeacherDashboardScreen(),
      ),
      GoRoute(
        path: '/teacher/profile',
        builder: (context, state) => const ProfileScreen(),
      ),
      GoRoute(
        path: '/teacher/courses',
        builder: (context, state) =>
            const CourseCatalogScreen(teacherMode: true),
      ),
      GoRoute(
        path: '/teacher/courses/new',
        builder: (context, state) => const CourseEditorScreen(),
      ),
      GoRoute(
        path: '/teacher/courses/:courseId/edit',
        builder: (context, state) =>
            CourseEditorScreen(courseId: state.pathParameters['courseId']!),
      ),
      GoRoute(
        path: '/teacher/courses/:courseId/lessons',
        builder: (context, state) =>
            TeacherLessonsScreen(courseId: state.pathParameters['courseId']!),
      ),
      GoRoute(
        path: '/teacher/courses/:courseId/exams',
        builder: (context, state) =>
            TeacherExamsScreen(courseId: state.pathParameters['courseId']!),
      ),
      GoRoute(
        path: '/teacher/courses/:courseId',
        builder: (context, state) => CourseDetailScreen(
          courseId: state.pathParameters['courseId']!,
          teacherMode: true,
        ),
      ),
      GoRoute(
        path: '/teacher/live',
        builder: (context, state) => const LiveStreamScreen(teacherMode: true),
      ),
      GoRoute(path: '/admin', builder: (context, state) => const AdminScreen()),
      GoRoute(
        path: '/admin/profile',
        builder: (context, state) => const ProfileScreen(),
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'We could not load your account. Check your connection and '
                'try again.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => GoRouter.of(context).refresh(),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
  onDispose(() {
    router.dispose();
    refresh.dispose();
  });
  return router;
}
