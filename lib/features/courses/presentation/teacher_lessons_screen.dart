import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers/firebase_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_widgets.dart';
import '../domain/course_failure.dart';
import '../domain/lesson.dart';

class TeacherLessonsScreen extends ConsumerWidget {
  const TeacherLessonsScreen({required this.courseId, super.key});

  final String courseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lessonsAsync = ref.watch(courseLessonsProvider(courseId));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Manage lessons')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _editLesson(context, ref, null, 0),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add lesson'),
      ),
      body: ResponsiveContent(
        child: lessonsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) => EmptyStateView(
            icon: Icons.wifi_off_rounded,
            title: 'Lessons unavailable',
            message: 'Lessons could not be loaded.',
            action: OutlinedButton.icon(
              onPressed: () => ref.invalidate(courseLessonsProvider(courseId)),
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Retry'),
            ),
          ),
          data: (lessons) {
            if (lessons.isEmpty) {
              return EmptyStateView(
                icon: Icons.video_library_outlined,
                title: 'No lessons yet',
                message:
                    'Add your first lesson with a video link or document '
                    'resource.',
                action: GradientPillButton(
                  label: 'Add lesson',
                  leadingIcon: Icons.add_rounded,
                  height: 46,
                  onPressed: () => _editLesson(context, ref, null, 0),
                ),
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              itemCount: lessons.length,
              separatorBuilder: (context, index) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final lesson = lessons[index];
                return ModernPanelCard(
                  onTap: () =>
                      _editLesson(context, ref, lesson, lessons.length),
                  padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          gradient: AppColors.brandGradient,
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: Center(
                          child: Text(
                            '${index + 1}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              lesson.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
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
                                if (lesson.videoUrl != null)
                                  const StatusPill(
                                    label: 'Video',
                                    icon: Icons.play_circle_outline_rounded,
                                  ),
                                if (lesson.resourceUrls.isNotEmpty)
                                  StatusPill(
                                    label:
                                        '${lesson.resourceUrls.length} '
                                        'resource(s)',
                                    icon: Icons.description_outlined,
                                    backgroundColor: AppColors.purpleBg,
                                    foregroundColor: AppColors.linkPurple,
                                  ),
                                if (lesson.videoUrl == null &&
                                    lesson.resourceUrls.isEmpty)
                                  const StatusPill(
                                    label: 'No resources',
                                    backgroundColor: Color(0xFFECEFF6),
                                    foregroundColor: AppColors.mutedInk,
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      PopupMenuButton<String>(
                        onSelected: (action) async {
                          if (action == 'edit') {
                            await _editLesson(
                              context,
                              ref,
                              lesson,
                              lessons.length,
                            );
                          } else if (action == 'up' && index > 0) {
                            await _move(
                              context,
                              ref,
                              lessons,
                              index,
                              index - 1,
                            );
                          } else if (action == 'down' &&
                              index < lessons.length - 1) {
                            await _move(
                              context,
                              ref,
                              lessons,
                              index,
                              index + 1,
                            );
                          } else if (action == 'delete') {
                            await _delete(context, ref, lesson);
                          }
                        },
                        itemBuilder: (context) => [
                          const PopupMenuItem(
                            value: 'edit',
                            child: Text('Edit'),
                          ),
                          if (index > 0)
                            const PopupMenuItem(
                              value: 'up',
                              child: Text('Move up'),
                            ),
                          if (index < lessons.length - 1)
                            const PopupMenuItem(
                              value: 'down',
                              child: Text('Move down'),
                            ),
                          const PopupMenuItem(
                            value: 'delete',
                            child: Text('Delete'),
                          ),
                        ],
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

  Future<void> _editLesson(
    BuildContext context,
    WidgetRef ref,
    Lesson? lesson,
    int currentCount,
  ) async {
    if (lesson == null && currentCount > 500) {
      _showMessage(context, 'A course can contain at most 501 lessons.');
      return;
    }
    final result = await showDialog<_LessonDraft>(
      context: context,
      builder: (context) => _LessonEditorDialog(
        lesson: lesson,
        order: lesson?.order ?? currentCount,
      ),
    );
    if (result == null || !context.mounted) return;

    try {
      await ref
          .read(courseRepositoryProvider)
          .saveLesson(
            lessonId: lesson?.id,
            courseId: courseId,
            title: result.title,
            description: result.description,
            order: result.order,
            videoUrl: result.videoUrl,
            resourceUrls: result.resourceUrls,
          );
      ref.invalidate(courseLessonsProvider(courseId));
    } on CourseFailure catch (failure) {
      if (context.mounted) _showMessage(context, failure.message);
    }
  }

  Future<void> _move(
    BuildContext context,
    WidgetRef ref,
    List<Lesson> lessons,
    int from,
    int to,
  ) async {
    try {
      await ref
          .read(courseRepositoryProvider)
          .moveLesson(courseId, lessons, from, to);
    } on CourseFailure catch (failure) {
      if (context.mounted) _showMessage(context, failure.message);
    }
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    Lesson lesson,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete lesson?'),
        content: Text('“${lesson.title}” will be removed from this course.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    try {
      await ref
          .read(courseRepositoryProvider)
          .deleteLesson(courseId, lesson.id);
      ref.invalidate(courseLessonsProvider(courseId));
    } on CourseFailure catch (failure) {
      if (context.mounted) _showMessage(context, failure.message);
    }
  }

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}

class _LessonDraft {
  const _LessonDraft({
    required this.title,
    required this.description,
    required this.order,
    required this.videoUrl,
    required this.resourceUrls,
  });

  final String title;
  final String description;
  final int order;
  final String? videoUrl;
  final List<String> resourceUrls;
}

class _LessonEditorDialog extends StatefulWidget {
  const _LessonEditorDialog({required this.lesson, required this.order});

  final Lesson? lesson;
  final int order;

  @override
  State<_LessonEditorDialog> createState() => _LessonEditorDialogState();
}

class _LessonEditorDialogState extends State<_LessonEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _videoController;
  late final TextEditingController _resourcesController;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.lesson?.title ?? '');
    _descriptionController = TextEditingController(
      text: widget.lesson?.description ?? '',
    );
    _videoController = TextEditingController(
      text: widget.lesson?.videoUrl ?? '',
    );
    _resourcesController = TextEditingController(
      text: widget.lesson?.resourceUrls.join('\n') ?? '',
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _videoController.dispose();
    _resourcesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.lesson == null ? 'Add lesson' : 'Edit lesson'),
      content: SizedBox(
        width: 480,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _titleController,
                  decoration: const InputDecoration(labelText: 'Lesson title'),
                  maxLength: 120,
                  validator: _requiredValidator,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descriptionController,
                  decoration: const InputDecoration(
                    labelText: 'Description (optional)',
                  ),
                  maxLines: 3,
                  maxLength: 2000,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _videoController,
                  decoration: const InputDecoration(
                    labelText: 'Video URL (optional)',
                    hintText: 'https://...',
                  ),
                  keyboardType: TextInputType.url,
                  validator: _urlValidator,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _resourcesController,
                  decoration: const InputDecoration(
                    labelText: 'Document/resource URLs',
                    helperText: 'Enter one http(s) URL per line (up to 10).',
                    alignLabelWithHint: true,
                  ),
                  minLines: 2,
                  maxLines: 5,
                  keyboardType: TextInputType.multiline,
                  validator: _resourcesValidator,
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Save lesson')),
      ],
    );
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final resources = _resourcesController.text
        .split(RegExp(r'[\r\n,]+'))
        .map((value) => value.trim())
        .where((value) => value.isNotEmpty)
        .toList();
    Navigator.pop(
      context,
      _LessonDraft(
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        order: widget.order,
        videoUrl: _videoController.text.trim().isEmpty
            ? null
            : _videoController.text.trim(),
        resourceUrls: resources,
      ),
    );
  }

  String? _requiredValidator(String? value) {
    return value == null || value.trim().isEmpty
        ? 'Enter a lesson title.'
        : null;
  }

  String? _urlValidator(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return null;
    return _isHttpUrl(text) ? null : 'Enter a valid http(s) URL.';
  }

  String? _resourcesValidator(String? value) {
    final resources = (value ?? '')
        .split(RegExp(r'[\r\n,]+'))
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toList();
    if (resources.length > 10) return 'Add no more than 10 resource URLs.';
    if (resources.any((url) => !_isHttpUrl(url))) {
      return 'Each resource must be a valid http(s) URL.';
    }
    return null;
  }

  bool _isHttpUrl(String value) {
    final uri = Uri.tryParse(value);
    return uri != null &&
        uri.hasAuthority &&
        (uri.scheme == 'https' || uri.scheme == 'http');
  }
}
