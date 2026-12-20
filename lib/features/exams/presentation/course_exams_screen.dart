import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers/firebase_providers.dart';
import 'exam_screen.dart';

class CourseExamsScreen extends ConsumerWidget {
  const CourseExamsScreen({required this.courseId, super.key});

  final String courseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repository = ref.watch(examRepositoryProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Exams')),
      body: StreamBuilder(
        stream: repository.watchCourseExams(courseId),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Exams could not be loaded.'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final exams = snapshot.data!;
          if (exams.isEmpty) {
            return const Center(child: Text('No exams are available.'));
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: exams.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final exam = exams[index];
              return Card(
                child: ListTile(
                  title: Text(exam.title),
                  subtitle: Text(
                    '${exam.durationMinutes} minutes - ${exam.passingScore}% to pass',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          ExamScreen(courseId: courseId, exam: exam),
                    ),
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
