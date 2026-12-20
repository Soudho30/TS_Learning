import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/providers/firebase_providers.dart';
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
        body: const _Message(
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
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: const [Text('You can only manage courses you own.')],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Course overview')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _CourseHero(course: course),
          const SizedBox(height: 20),
          _CourseStatusCard(course: course),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: () => context.push('/teacher/courses/${course.id}/edit'),
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Edit course'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () =>
                context.push('/teacher/courses/${course.id}/lessons'),
            icon: const Icon(Icons.video_library_outlined),
            label: const Text('Manage lessons'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () =>
                context.push('/teacher/courses/${course.id}/exams'),
            icon: const Icon(Icons.quiz_outlined),
            label: const Text('Manage exams'),
          ),
          const SizedBox(height: 10),
          FilledButton.tonal(
            onPressed: () async {
              final next = course.status == CourseStatus.published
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
            child: Text(
              course.status == CourseStatus.published
                  ? 'Unpublish course'
                  : 'Publish course',
            ),
          ),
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
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            const Icon(Icons.info_outline),
            const SizedBox(width: 12),
            Expanded(child: Text('Course status: ${course.status.name}')),
            Text(course.isFree ? 'Free' : 'Paid'),
          ],
        ),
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
      appBar: AppBar(title: const Text('Course details')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _CourseHero(course: course),
          const SizedBox(height: 20),
          enrollmentAsync.when(
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(12),
                child: CircularProgressIndicator(),
              ),
            ),
            error: (error, stackTrace) => const _Message(
              title: 'Enrollment status unavailable',
              message: 'Check your connection and try again.',
            ),
            data: (enrollment) {
              final isEnrolled = enrollment?.status == 'active';
              if (!isEnrolled) {
                if (!course.isFree) {
                  return const _Message(
                    title: 'Paid access is locked',
                    message:
                        'Checkout is not configured. Paid access can only be '
                        'unlocked after trusted backend payment verification.',
                  );
                }
                return FilledButton.icon(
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
                  icon: const Icon(Icons.school_outlined),
                  label: const Text('Enroll for free'),
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _StudentLessonSection(course: course),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: () => context.push(
                      '/student/courses/${course.id}/exams',
                    ),
                    icon: const Icon(Icons.quiz_outlined),
                    label: const Text('Open exams'),
                  ),
                ],
              );
            },
          ),
        ],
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
      error: (error, stackTrace) => const _Message(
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
        error: (error, stackTrace) => const _Message(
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

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Your learning',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 10),
              LinearProgressIndicator(value: percent),
              const SizedBox(height: 6),
              Text('$completedCount of ${lessons.length} lessons complete'),
              const SizedBox(height: 16),
              if (lessons.isEmpty)
                const Text('The teacher has not added lessons yet.')
              else
                ...lessons.map(
                  (lesson) => _StudentLessonCard(
                    courseId: course.id,
                    lesson: lesson,
                    completed: completedIds.contains(lesson.id),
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
    required this.lesson,
    required this.completed,
  });

  final String courseId;
  final Lesson lesson;
  final bool completed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      child: ExpansionTile(
        leading: Icon(
          completed ? Icons.check_circle : Icons.play_circle_outline,
          color: completed ? Theme.of(context).colorScheme.primary : null,
        ),
        title: Text(lesson.title),
        subtitle: Text(lesson.description),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          if (lesson.videoUrl case final videoUrl?)
            _ResourceLink(label: 'Open lesson video', url: videoUrl),
          for (var index = 0; index < lesson.resourceUrls.length; index++)
            _ResourceLink(
              label: 'Open resource ${index + 1}',
              url: lesson.resourceUrls[index],
            ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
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
              icon: Icon(completed ? Icons.undo : Icons.check),
              label: Text(completed ? 'Mark incomplete' : 'Mark complete'),
            ),
          ),
        ],
      ),
    );
  }
}

class _ResourceLink extends StatelessWidget {
  const _ResourceLink({required this.label, required this.url});

  final String label;
  final String url;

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
        icon: const Icon(Icons.open_in_new),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (course.thumbnailUrl case final url?)
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.network(
              url,
              height: 210,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) =>
                  const _HeroPlaceholder(),
            ),
          )
        else
          const _HeroPlaceholder(),
        const SizedBox(height: 18),
        Text(course.category, style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 8),
        Text(course.title, style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 8),
        Text('By ${course.teacherName}'),
        const SizedBox(height: 12),
        Text(course.description),
        const SizedBox(height: 16),
        Chip(
          label: Text(
            course.isFree
                ? 'Free'
                : 'Paid • ${course.price.toStringAsFixed(2)}',
          ),
        ),
      ],
    );
  }
}

class _HeroPlaceholder extends StatelessWidget {
  const _HeroPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 190,
      width: double.infinity,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Icon(Icons.menu_book_outlined, size: 52),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 6),
          Text(message, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

void _showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}
