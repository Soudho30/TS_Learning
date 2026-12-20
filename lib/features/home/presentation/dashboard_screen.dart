import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers/firebase_providers.dart';
import '../../auth/domain/app_user.dart';
import '../../auth/domain/auth_failure.dart';

class StudentDashboardScreen extends StatelessWidget {
  const StudentDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      const _DashboardScreen(role: UserRole.student);
}

class TeacherDashboardScreen extends StatelessWidget {
  const TeacherDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      const _DashboardScreen(role: UserRole.teacher);
}

class _DashboardScreen extends ConsumerWidget {
  const _DashboardScreen({required this.role});

  final UserRole role;

  String get _title => switch (role) {
    UserRole.student => 'Student dashboard',
    UserRole.teacher => 'Teacher dashboard',
    UserRole.admin => 'Admin workspace',
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(currentAppUserProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(_title),
        actions: [
          IconButton(
            tooltip: 'Profile',
            onPressed: () => context.push(
              role == UserRole.student
                  ? '/student/profile'
                  : '/teacher/profile',
            ),
            icon: const Icon(Icons.account_circle_outlined),
          ),
          IconButton(
            tooltip: 'Sign out',
            onPressed: () async {
              try {
                await ref.read(authRepositoryProvider).signOut();
              } on AuthFailure catch (failure) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context)
                      .showSnackBar(SnackBar(content: Text(failure.message)));
                }
              }
            },
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: Center(
        child: userAsync.when(
          loading: () => const CircularProgressIndicator(),
          error: (error, stackTrace) => const Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Your profile could not be loaded. Check your connection and '
              'try again.',
              textAlign: TextAlign.center,
            ),
          ),
          data: (user) {
            if (user == null) {
              return const Text('Your profile is unavailable.');
            }
            return Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircleAvatar(
                    radius: 32,
                    child: Text(
                      user.name.isEmpty ? '?' : user.name[0].toUpperCase(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Welcome, ${user.name}',
                    style: Theme.of(context).textTheme.headlineSmall,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(user.email),
                  const SizedBox(height: 24),
                  if (role == UserRole.student) ...[
                    const Text(
                      'Explore courses, enroll for free, and track your '
                      'learning progress.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed: () => context.push('/student/courses'),
                      icon: const Icon(Icons.search),
                      label: const Text('Explore courses'),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: () => context.push('/student/my-courses'),
                      icon: const Icon(Icons.bookmark_outline),
                      label: const Text('My courses'),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: () => context.push('/student/live'),
                      icon: const Icon(Icons.live_tv_outlined),
                      label: const Text('Live streams'),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: () => context.push('/student/notifications'),
                      icon: const Icon(Icons.notifications_outlined),
                      label: const Text('Notifications'),
                    ),
                  ] else if (role == UserRole.teacher) ...[
                    const Text(
                      'Create courses, organize lessons, and manage '
                      'publishing.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed: () => context.push('/teacher/courses'),
                      icon: const Icon(Icons.video_library_outlined),
                      label: const Text('Manage courses'),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: () => context.push('/teacher/live'),
                      icon: const Icon(Icons.live_tv_outlined),
                      label: const Text('Manage live streams'),
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
