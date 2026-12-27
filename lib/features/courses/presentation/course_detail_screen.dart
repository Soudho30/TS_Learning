import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/providers/firebase_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_widgets.dart';
import '../domain/course.dart';
import '../domain/course_failure.dart';
import '../domain/lesson.dart';

class CourseDetailScreen extends ConsumerWidget {
  const CourseDetailScreen({
    required this.courseId,
    required this.teacherMode,
    super.key,
  });

  final String courseId;
  final bool teacherMode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final courseAsync = ref.watch(courseProvider(courseId));

    return courseAsync.when(
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (error, stackTrace) => Scaffold(
        appBar: AppBar(),
        body: const EmptyStateView(
          icon: Icons.error_outline_rounded,
          title: 'Course unavailable',
          message: 'This course could not be loaded. Check your connection.',
        ),
      ),
      data: (course) => teacherMode
          ? _TeacherCourseDetails(course: course)
          : _StudentCourseDetails(course: course),
    );
  }
}

class _TeacherCourseDetails extends ConsumerWidget {
  const _TeacherCourseDetails({required this.course});

  final Course course;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentUid = ref.watch(firebaseAuthProvider).currentUser?.uid;
    if (currentUid != course.teacherId) {
      return Scaffold(
        appBar: AppBar(title: const Text('Course overview')),
        body: const EmptyStateView(
          icon: Icons.lock_outline_rounded,
          title: 'Access restricted',
          message: 'You can only manage courses you own.',
        ),
      );
    }

    final isPublished = course.status == CourseStatus.published;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Course overview')),
      body: ResponsiveContent(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _CourseHero(course: course),
            const SizedBox(height: 16),
            _CourseStatusCard(course: course),
            const SizedBox(height: 22),
            const SectionHeader(title: 'Manage course'),
            const SizedBox(height: 12),
            _ManagementActionTile(
              icon: Icons.edit_rounded,
              colors: const [Color(0xFF005CFF), Color(0xFF3E7BFA)],
              title: 'Edit course',
              subtitle: 'Update title, thumbnail, category & pricing',
              onTap: () => context.push('/teacher/courses/${course.id}/edit'),
            ),
            const SizedBox(height: 10),
            _ManagementActionTile(
              icon: Icons.video_library_rounded,
              colors: const [Color(0xFF4F46F5), Color(0xFF7C3AED)],
              title: 'Manage lessons',
              subtitle: 'Add, reorder, and organize video & document lessons',
              onTap: () =>
                  context.push('/teacher/courses/${course.id}/lessons'),
            ),
            const SizedBox(height: 10),
            _ManagementActionTile(
              icon: Icons.quiz_rounded,
              colors: const [Color(0xFF0EA5E9), Color(0xFF0284C7)],
              title: 'Manage exams',
              subtitle: 'Create assessments and manage exam questions',
              onTap: () => context.push('/teacher/courses/${course.id}/exams'),
            ),
            const SizedBox(height: 20),
            GradientPillButton(
              label: isPublished ? 'Unpublish course' : 'Publish course',
              leadingIcon: isPublished
                  ? Icons.visibility_off_outlined
                  : Icons.public_rounded,
              onPressed: () async {
                final next = isPublished
                    ? CourseStatus.unpublished
                    : CourseStatus.published;
                try {
                  await ref
                      .read(courseRepositoryProvider)
                      .setCourseStatus(course, next);
                  ref.invalidate(courseProvider(course.id));
                } on CourseFailure catch (failure) {
                  if (context.mounted) _showMessage(context, failure.message);
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ManagementActionTile extends StatelessWidget {
  const _ManagementActionTile({
    required this.icon,
    required this.colors,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final List<Color> colors;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ModernPanelCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          GradientIconBadge(icon: icon, colors: colors),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.headingInk,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: AppColors.mutedInk,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppColors.mutedInk),
        ],
      ),
    );
  }
}

class _CourseStatusCard extends StatelessWidget {
  const _CourseStatusCard({required this.course});

  final Course course;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, label, icon) = switch (course.status) {
      CourseStatus.published => (
        AppColors.successBg,
        AppColors.success,
        'Published',
        Icons.public_rounded,
      ),
      CourseStatus.draft => (
        AppColors.warningBg,
        AppColors.warning,
        'Draft',
        Icons.edit_note_rounded,
      ),
      CourseStatus.unpublished => (
        const Color(0xFFECEFF6),
        AppColors.mutedInk,
        'Unpublished',
        Icons.visibility_off_outlined,
      ),
    };

    return ModernPanelCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          SoftIconBadge(
            icon: icon,
            size: 40,
            iconSize: 20,
            backgroundColor: bg,
            iconColor: fg,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Course status',
                  style: TextStyle(color: AppColors.mutedInk, fontSize: 12.5),
                ),
                Text(
                  label,
                  style: TextStyle(
                    color: fg,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          StatusPill(
            label: course.isFree
                ? 'Free'
                : 'Paid • ${course.price.toStringAsFixed(2)}',
            backgroundColor: course.isFree
                ? AppColors.infoBg
                : AppColors.purpleBg,
            foregroundColor: course.isFree
                ? AppColors.linkBlue
                : AppColors.linkPurple,
          ),
        ],
      ),
    );
  }
}

class _StudentCourseDetails extends ConsumerWidget {
  const _StudentCourseDetails({required this.course});

  final Course course;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enrollmentAsync = ref.watch(courseEnrollmentProvider(course.id));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Course details')),
      body: ResponsiveContent(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _CourseHero(course: course),
            const SizedBox(height: 20),
            enrollmentAsync.when(
              loading: () => const Center(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: CircularProgressIndicator(),
                ),
              ),
              error: (error, stackTrace) => const _InfoBanner(
                icon: Icons.wifi_off_rounded,
                title: 'Enrollment status unavailable',
                message: 'Check your connection and try again.',
              ),
              data: (enrollment) {
                final isEnrolled = enrollment?.status == 'active';
                if (!isEnrolled) {
                  if (!course.isFree) {
                    return const _InfoBanner(
                      icon: Icons.lock_outline_rounded,
                      title: 'Paid access is locked',
                      message:
                          'Checkout is not configured. Paid access can only be '
                          'unlocked after trusted backend payment verification.',
                      backgroundColor: AppColors.warningBg,
                      accentColor: AppColors.warning,
                    );
                  }
                  return GradientPillButton(
                    label: 'Enroll for free',
                    leadingIcon: Icons.school_rounded,
                    onPressed: () async {
                      try {
                        await ref
                            .read(courseRepositoryProvider)
                            .enrollFreeCourse(course);
                        ref.invalidate(courseEnrollmentProvider(course.id));
                        ref.invalidate(studentEnrollmentsProvider);
                      } on CourseFailure catch (failure) {
                        if (context.mounted) {
                          _showMessage(context, failure.message);
                        }
                      }
                    },
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _StudentLessonSection(course: course),
                    const SizedBox(height: 18),
                    ModernPanelCard(
                      onTap: () =>
                          context.push('/student/courses/${course.id}/exams'),
                      padding: const EdgeInsets.all(14),
                      child: const Row(
                        children: [
                          GradientIconBadge(
                            icon: Icons.quiz_rounded,
                            colors: [AppColors.indigo, AppColors.violet],
                          ),
                          SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Open exams',
                                  style: TextStyle(
                                    color: AppColors.headingInk,
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  'Test your knowledge for this course',
                                  style: TextStyle(
                                    color: AppColors.mutedInk,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            color: AppColors.mutedInk,
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _StudentLessonSection extends ConsumerWidget {
  const _StudentLessonSection({required this.course});

  final Course course;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lessonsAsync = ref.watch(courseLessonsProvider(course.id));
    final progressAsync = ref.watch(courseProgressProvider(course.id));
    return lessonsAsync.when(
      loading: () => const Center(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: CircularProgressIndicator(),
        ),
      ),
      error: (error, stackTrace) => const _InfoBanner(
        icon: Icons.error_outline_rounded,
        title: 'Lessons unavailable',
        message: 'Check your connection or confirm that you are enrolled.',
      ),
      data: (lessons) => progressAsync.when(
        loading: () => const Center(
          child: Padding(
            padding: EdgeInsets.all(20),
            child: CircularProgressIndicator(),
          ),
        ),
        error: (error, stackTrace) => const _InfoBanner(
          icon: Icons.error_outline_rounded,
          title: 'Progress unavailable',
          message: 'Your lessons are available, but progress could not load.',
        ),
        data: (progress) {
          final completedIds = progress
              .where((item) => item.completed)
              .map((item) => item.lessonId)
              .toSet();
          final completedCount = lessons
              .where((lesson) => completedIds.contains(lesson.id))
              .length;
          final percent = lessons.isEmpty
              ? 0.0
              : completedCount / lessons.length;
          final percentLabel = (percent * 100).round();

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ModernPanelCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Your learning progress',
                            style: TextStyle(
                              color: AppColors.headingInk,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        StatusPill(
                          label: '$percentLabel%',
                          backgroundColor: percent >= 1.0
                              ? AppColors.successBg
                              : AppColors.infoBg,
                          foregroundColor: percent >= 1.0
                              ? AppColors.success
                              : AppColors.linkBlue,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: percent,
                        minHeight: 8,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '$completedCount of ${lessons.length} lessons complete',
                      style: const TextStyle(
                        color: AppColors.mutedInk,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              const SectionHeader(title: 'Course lessons'),
              const SizedBox(height: 10),
              if (lessons.isEmpty)
                const ModernPanelCard(
                  child: Text(
                    'The teacher has not added lessons yet.',
                    style: TextStyle(color: AppColors.mutedInk),
                  ),
                )
              else
                ...lessons.asMap().entries.map(
                  (entry) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _StudentLessonCard(
                      courseId: course.id,
                      index: entry.key + 1,
                      lesson: entry.value,
                      completed: completedIds.contains(entry.value.id),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _StudentLessonCard extends ConsumerWidget {
  const _StudentLessonCard({
    required this.courseId,
    required this.index,
    required this.lesson,
    required this.completed,
  });

  final String courseId;
  final int index;
  final Lesson lesson;
  final bool completed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          leading: completed
              ? const SoftIconBadge(
                  icon: Icons.check_rounded,
                  size: 38,
                  iconSize: 20,
                  radius: 12,
                  backgroundColor: AppColors.successBg,
                  iconColor: AppColors.success,
                )
              : Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.infoBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: Text(
                      '$index',
                      style: const TextStyle(
                        color: AppColors.primaryBlue,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
          title: Text(
            lesson.title,
            style: const TextStyle(
              color: AppColors.headingInk,
              fontWeight: FontWeight.w700,
            ),
          ),
          subtitle: lesson.description.isEmpty
              ? null
              : Text(
                  lesson.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.mutedInk,
                    fontSize: 13,
                  ),
                ),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          children: [
            if (lesson.videoUrl case final videoUrl?)
              _ResourceLink(
                label: 'Open lesson video',
                url: videoUrl,
                icon: Icons.play_circle_outline_rounded,
              ),
            for (var i = 0; i < lesson.resourceUrls.length; i++)
              _ResourceLink(
                label: 'Open resource ${i + 1}',
                url: lesson.resourceUrls[i],
                icon: Icons.description_outlined,
              ),
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.tonalIcon(
                onPressed: () async {
                  try {
                    await ref
                        .read(courseRepositoryProvider)
                        .setLessonCompleted(
                          courseId: courseId,
                          lessonId: lesson.id,
                          completed: !completed,
                        );
                    ref.invalidate(courseProgressProvider(courseId));
                  } on CourseFailure catch (failure) {
                    if (context.mounted) _showMessage(context, failure.message);
                  }
                },
                icon: Icon(
                  completed ? Icons.undo_rounded : Icons.check_rounded,
                  size: 18,
                ),
                label: Text(completed ? 'Mark incomplete' : 'Mark complete'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ResourceLink extends StatelessWidget {
  const _ResourceLink({
    required this.label,
    required this.url,
    required this.icon,
  });

  final String label;
  final String url;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: TextButton.icon(
        onPressed: () async {
          final uri = Uri.tryParse(url);
          if (uri == null ||
              (uri.scheme != 'https' && uri.scheme != 'http') ||
              !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
            if (context.mounted) {
              _showMessage(context, 'This link could not be opened.');
            }
          }
        },
        icon: Icon(icon, size: 19),
        label: Text(label),
      ),
    );
  }
}

class _CourseHero extends StatelessWidget {
  const _CourseHero({required this.course});

  final Course course;

  @override
  Widget build(BuildContext context) {
    return ModernPanelCard(
      padding: EdgeInsets.zero,
      radius: 24,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (course.thumbnailUrl case final url?)
            Image.network(
              url,
              height: 210,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) =>
                  const CourseCoverPlaceholder(height: 190),
            )
          else
            const CourseCoverPlaceholder(height: 190),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    StatusPill(label: course.category),
                    StatusPill(
                      label: course.isFree
                          ? 'Free'
                          : 'Paid • ${course.price.toStringAsFixed(2)}',
                      backgroundColor: course.isFree
                          ? AppColors.successBg
                          : AppColors.purpleBg,
                      foregroundColor: course.isFree
                          ? AppColors.success
                          : AppColors.linkPurple,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  course.title,
                  style: const TextStyle(
                    color: AppColors.headingInk,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    UserAvatarBadge(name: course.teacherName, radius: 14),
                    const SizedBox(width: 8),
                    Text(
                      'By ${course.teacherName}',
                      style: const TextStyle(
                        color: AppColors.mutedInk,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                if (course.description.trim().isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Text(
                    course.description,
                    style: const TextStyle(
                      color: AppColors.headingInk,
                      fontSize: 14.5,
                      height: 1.5,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoBanner extends StatelessWidget {
  const _InfoBanner({
    required this.icon,
    required this.title,
    required this.message,
    this.backgroundColor = AppColors.infoBg,
    this.accentColor = AppColors.primaryBlue,
  });

  final IconData icon;
  final String title;
  final String message;
  final Color backgroundColor;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: accentColor, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: accentColor,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  message,
                  style: const TextStyle(
                    color: AppColors.headingInk,
                    fontSize: 13.5,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

void _showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}
