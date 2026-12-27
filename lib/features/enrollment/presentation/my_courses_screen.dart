import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers/firebase_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_widgets.dart';

class MyCoursesScreen extends ConsumerWidget {
  const MyCoursesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enrollmentsAsync = ref.watch(studentEnrollmentsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('My courses')),
      body: ResponsiveContent(
        child: enrollmentsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) => EmptyStateView(
            icon: Icons.wifi_off_rounded,
            title: 'Courses unavailable',
            message: 'Your courses could not be loaded. Check your connection.',
            action: OutlinedButton.icon(
              onPressed: () => ref.invalidate(studentEnrollmentsProvider),
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Retry'),
            ),
          ),
          data: (enrollments) {
            if (enrollments.isEmpty) {
              return EmptyStateView(
                icon: Icons.bookmark_border_rounded,
                title: 'No courses enrolled yet',
                message:
                    'You have not enrolled in any courses yet. Browse courses '
                    'to get started.',
                action: GradientPillButton(
                  label: 'Explore courses',
                  trailingIcon: Icons.arrow_forward_rounded,
                  height: 48,
                  onPressed: () => context.push('/student/courses'),
                ),
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: enrollments.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final enrollment = enrollments[index];
                final courseAsync = ref.watch(
                  courseProvider(enrollment.courseId),
                );
                return courseAsync.when(
                  loading: () => const ModernPanelCard(
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: SizedBox.square(
                        dimension: 24,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      title: Text('Loading course…'),
                    ),
                  ),
                  error: (error, stackTrace) => ModernPanelCard(
                    child: Row(
                      children: [
                        const SoftIconBadge(
                          icon: Icons.error_outline_rounded,
                          backgroundColor: AppColors.liveRedBg,
                          iconColor: AppColors.liveRed,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Course ${enrollment.courseId} unavailable',
                                style: const TextStyle(
                                  color: AppColors.headingInk,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              const Text(
                                'This course could not be opened.',
                                style: TextStyle(
                                  color: AppColors.mutedInk,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  data: (course) => ModernPanelCard(
                    onTap: () => context.push('/student/courses/${course.id}'),
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: SizedBox(
                            width: 68,
                            height: 68,
                            child: course.thumbnailUrl != null
                                ? Image.network(
                                    course.thumbnailUrl!,
                                    fit: BoxFit.cover,
                                    errorBuilder:
                                        (context, error, stackTrace) =>
                                            const CourseCoverPlaceholder(
                                              height: 68,
                                            ),
                                  )
                                : const CourseCoverPlaceholder(height: 68),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              StatusPill(label: course.category),
                              const SizedBox(height: 6),
                              Text(
                                course.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColors.headingInk,
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                course.teacherName,
                                style: const TextStyle(
                                  color: AppColors.mutedInk,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SoftIconBadge(
                          icon: Icons.chevron_right_rounded,
                          size: 34,
                          iconSize: 20,
                          radius: 10,
                          backgroundColor: AppColors.surfaceSoft,
                          iconColor: AppColors.mutedInk,
                        ),
                      ],
                    ),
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
