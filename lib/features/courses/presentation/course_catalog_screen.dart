import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers/firebase_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_widgets.dart';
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
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(widget.teacherMode ? 'My courses' : 'Explore courses'),
        actions: [
          if (!widget.teacherMode)
            IconButton(
              tooltip: 'My courses',
              onPressed: () => context.push('/student/my-courses'),
              icon: const Icon(Icons.bookmark_outline_rounded),
            ),
        ],
      ),
      floatingActionButton: widget.teacherMode
          ? FloatingActionButton.extended(
              onPressed: () => context.push('/teacher/courses/new'),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Create course'),
            )
          : null,
      body: ResponsiveContent(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: TextField(
                controller: _searchController,
                onChanged: (value) => setState(() => _query = value.trim()),
                decoration: InputDecoration(
                  hintText: 'Search title, teacher, or category',
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: AppColors.mutedInk,
                  ),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _query = '');
                          },
                          icon: const Icon(Icons.clear_rounded),
                        ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                ),
              ),
            ),
            Expanded(
              child: coursesAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, stackTrace) => EmptyStateView(
                  icon: Icons.wifi_off_rounded,
                  title: 'Could not load courses',
                  message: 'Check your connection and try again.',
                  action: OutlinedButton.icon(
                    onPressed: () => widget.teacherMode && userId != null
                        ? ref.invalidate(teacherCoursesProvider(userId))
                        : ref.invalidate(publishedCoursesProvider),
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Retry'),
                  ),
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
                    return EmptyStateView(
                      icon: courses.isEmpty
                          ? Icons.menu_book_rounded
                          : Icons.search_off_rounded,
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
                      action: widget.teacherMode && courses.isEmpty
                          ? GradientPillButton(
                              label: 'Create course',
                              leadingIcon: Icons.add_rounded,
                              height: 46,
                              onPressed: () =>
                                  context.push('/teacher/courses/new'),
                            )
                          : null,
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                    itemCount: visible.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 14),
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

    return ModernPanelCard(
      onTap: () => context.push(destination),
      padding: EdgeInsets.zero,
      radius: 22,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              if (course.thumbnailUrl case final url?)
                Image.network(
                  url,
                  height: 164,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) =>
                      const CourseCoverPlaceholder(height: 148),
                )
              else
                const CourseCoverPlaceholder(height: 140),
              Positioned(
                top: 12,
                left: 12,
                child: StatusPill(
                  label: course.category,
                  backgroundColor: Colors.white.withValues(alpha: 0.94),
                  foregroundColor: AppColors.headingInk,
                ),
              ),
              if (teacherMode)
                Positioned(
                  top: 12,
                  right: 12,
                  child: _CourseStatusPill(status: course.status),
                ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  course.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.headingInk,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    UserAvatarBadge(name: course.teacherName, radius: 13),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        course.teacherName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.mutedInk,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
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
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CourseStatusPill extends StatelessWidget {
  const _CourseStatusPill({required this.status});

  final CourseStatus status;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, label) = switch (status) {
      CourseStatus.published => (
        AppColors.successBg,
        AppColors.success,
        'Published',
      ),
      CourseStatus.draft => (AppColors.warningBg, AppColors.warning, 'Draft'),
      CourseStatus.unpublished => (
        const Color(0xFFECEFF6),
        AppColors.mutedInk,
        'Unpublished',
      ),
    };

    return StatusPill(label: label, backgroundColor: bg, foregroundColor: fg);
  }
}
