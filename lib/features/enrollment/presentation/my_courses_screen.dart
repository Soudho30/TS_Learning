import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers/firebase_providers.dart';

class MyCoursesScreen extends ConsumerWidget {
  const MyCoursesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enrollmentsAsync = ref.watch(studentEnrollmentsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('My courses')),
      body: enrollmentsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Your courses could not be loaded.'),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () => ref.invalidate(studentEnrollmentsProvider),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
        data: (enrollments) {
          if (enrollments.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Text(
                  'You have not enrolled in any courses yet. Browse courses '
                  'to get started.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: enrollments.length,
            separatorBuilder: (context, index) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final enrollment = enrollments[index];
              final courseAsync = ref.watch(
                courseProvider(enrollment.courseId),
              );
              return courseAsync.when(
                loading: () => const Card(
                  child: ListTile(
                    leading: CircularProgressIndicator(),
                    title: Text('Loading course…'),
                  ),
                ),
                error: (error, stackTrace) => Card(
                  child: ListTile(
                    leading: const Icon(Icons.error_outline),
                    title: Text('Course ${enrollment.courseId} unavailable'),
                    subtitle: const Text('This course could not be opened.'),
                  ),
                ),
                data: (course) => Card(
                  child: ListTile(
                    leading: const Icon(Icons.menu_book_outlined),
                    title: Text(course.title),
                    subtitle: Text(
                      '${course.teacherName} • ${course.category}',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/student/courses/${course.id}'),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
