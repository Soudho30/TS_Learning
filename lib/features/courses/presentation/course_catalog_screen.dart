import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers/firebase_providers.dart';
import '../domain/course.dart';

class CourseCatalogScreen extends ConsumerStatefulWidget {
  const CourseCatalogScreen({required this.teacherMode, super.key});

  final bool teacherMode;

  @override
  ConsumerState<CourseCatalogScreen> createState() =>
      _CourseCatalogScreenState();
}

class _CourseCatalogScreenState extends ConsumerState<CourseCatalogScreen> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final userId = ref.watch(firebaseAuthProvider).currentUser?.uid;
    final coursesAsync = widget.teacherMode && userId != null
        ? ref.watch(teacherCoursesProvider(userId))
        : ref.watch(publishedCoursesProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.teacherMode ? 'My courses' : 'Explore courses'),
        actions: [
          if (!widget.teacherMode)
            IconButton(
              tooltip: 'My courses',
              onPressed: () => context.push('/student/my-courses'),
              icon: const Icon(Icons.bookmark_outline),
            ),
        ],
      ),
      floatingActionButton: widget.teacherMode
          ? FloatingActionButton.extended(
              onPressed: () => context.push('/teacher/courses/new'),
              icon: const Icon(Icons.add),
              label: const Text('Create course'),
            )
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: TextField(
              controller: _searchController,
              onChanged: (value) => setState(() => _query = value.trim()),
              decoration: InputDecoration(
                hintText: 'Search title, teacher, or category',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                        icon: const Icon(Icons.clear),
                      ),
              ),
            ),
          ),
          Expanded(
            child: coursesAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stackTrace) => _LoadError(
                onRetry: () => widget.teacherMode && userId != null
                    ? ref.invalidate(teacherCoursesProvider(userId))
                    : ref.invalidate(publishedCoursesProvider),
              ),
              data: (courses) {
                final query = _query.toLowerCase();
                final visible = courses.where((course) {
                  return query.isEmpty ||
                      course.title.toLowerCase().contains(query) ||
                      course.teacherName.toLowerCase().contains(query) ||
                      course.category.toLowerCase().contains(query);
                }).toList();

                if (visible.isEmpty) {
                  return _EmptyState(
                    title: courses.isEmpty
                        ? widget.teacherMode
                              ? 'No courses yet'
                              : 'No published courses yet'
                        : 'No matching courses',
                    message: courses.isEmpty
                        ? widget.teacherMode
                              ? 'Create a course to start building your class.'
                              : 'Check back soon for new learning opportunities.'
                        : 'Try a different title, teacher, or category.',
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                  itemCount: visible.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 12),
                  itemBuilder: (context, index) => _CourseCard(
                    course: visible[index],
                    teacherMode: widget.teacherMode,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _CourseCard extends StatelessWidget {
  const _CourseCard({required this.course, required this.teacherMode});

  final Course course;
  final bool teacherMode;

  @override
  Widget build(BuildContext context) {
    final destination = teacherMode
        ? '/teacher/courses/${course.id}'
        : '/student/courses/${course.id}';
    final colors = Theme.of(context).colorScheme;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push(destination),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (course.thumbnailUrl case final url?)
              Image.network(
                url,
                height: 160,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) =>
                    const _CoursePlaceholder(height: 120),
              )
            else
              const _CoursePlaceholder(height: 120),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          course.category,
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(color: colors.primary),
                        ),
                      ),
                      _CourseStatusChip(
                        course: course,
                        teacherMode: teacherMode,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    course.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'By ${course.teacherName}',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    course.isFree
                        ? 'Free'
                        : 'Paid • ${course.price.toStringAsFixed(2)}',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: course.isFree ? colors.primary : colors.onSurface,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CourseStatusChip extends StatelessWidget {
  const _CourseStatusChip({required this.course, required this.teacherMode});

  final Course course;
  final bool teacherMode;

  @override
  Widget build(BuildContext context) {
    if (!teacherMode) {
      return const SizedBox.shrink();
    }
    return Chip(
      visualDensity: VisualDensity.compact,
      label: Text(course.status.name),
    );
  }
}

class _CoursePlaceholder extends StatelessWidget {
  const _CoursePlaceholder({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: ColoredBox(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        child: Icon(
          Icons.menu_book_outlined,
          size: 44,
          color: Theme.of(context).colorScheme.primary,
        ),
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return _EmptyState(
      title: 'Could not load courses',
      message: 'Check your connection and try again.',
      action: OutlinedButton(onPressed: onRetry, child: const Text('Retry')),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.title, required this.message, this.action});

  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center),
            if (action != null) ...[const SizedBox(height: 16), action!],
          ],
        ),
      ),
    );
  }
}
