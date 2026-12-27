import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers/firebase_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_widgets.dart';
import 'exam_screen.dart';

class CourseExamsScreen extends ConsumerWidget {
  const CourseExamsScreen({required this.courseId, super.key});

  final String courseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repository = ref.watch(examRepositoryProvider);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Exams')),
      body: ResponsiveContent(
        child: StreamBuilder(
          stream: repository.watchCourseExams(courseId),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const EmptyStateView(
                icon: Icons.wifi_off_rounded,
                title: 'Exams unavailable',
                message: 'Exams could not be loaded. Check your connection.',
              );
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final exams = snapshot.data!;
            if (exams.isEmpty) {
              return const EmptyStateView(
                icon: Icons.quiz_outlined,
                title: 'No exams yet',
                message: 'No exams are available for this course right now.',
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: exams.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final exam = exams[index];
                return ModernPanelCard(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          ExamScreen(courseId: courseId, exam: exam),
                    ),
                  ),
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      const GradientIconBadge(
                        icon: Icons.quiz_rounded,
                        colors: [AppColors.indigo, AppColors.violet],
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              exam.title,
                              style: const TextStyle(
                                color: AppColors.headingInk,
                                fontSize: 15.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              children: [
                                StatusPill(
                                  label: '${exam.durationMinutes} min',
                                  icon: Icons.schedule_rounded,
                                ),
                                StatusPill(
                                  label: '${exam.passingScore}% to pass',
                                  icon: Icons.check_circle_outline_rounded,
                                  backgroundColor: AppColors.successBg,
                                  foregroundColor: AppColors.success,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.mutedInk,
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
