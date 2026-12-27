import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers/firebase_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_widgets.dart';
import '../domain/exam.dart';

class TeacherExamsScreen extends ConsumerWidget {
  const TeacherExamsScreen({required this.courseId, super.key});

  final String courseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final exams = ref.watch(_teacherExamsProvider(courseId));
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Manage exams')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _editExam(context, ref, null),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add exam'),
      ),
      body: ResponsiveContent(
        child: exams.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => const EmptyStateView(
            icon: Icons.wifi_off_rounded,
            title: 'Exams unavailable',
            message: 'Exams could not be loaded.',
          ),
          data: (items) {
            if (items.isEmpty) {
              return EmptyStateView(
                icon: Icons.quiz_outlined,
                title: 'No exams yet',
                message: 'Create an exam and add its questions.',
                action: GradientPillButton(
                  label: 'Add exam',
                  leadingIcon: Icons.add_rounded,
                  height: 46,
                  onPressed: () => _editExam(context, ref, null),
                ),
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final exam = items[index];
                return ModernPanelCard(
                  onTap: () => _editQuestions(context, ref, exam),
                  padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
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
                                StatusPill(
                                  label: '${exam.durationMinutes} min',
                                  icon: Icons.schedule_rounded,
                                ),
                                StatusPill(
                                  label: '${exam.passingScore}% pass',
                                  backgroundColor: AppColors.successBg,
                                  foregroundColor: AppColors.success,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      PopupMenuButton<String>(
                        onSelected: (action) async {
                          if (action == 'edit') {
                            await _editExam(context, ref, exam);
                          } else if (action == 'questions') {
                            await _editQuestions(context, ref, exam);
                          } else if (action == 'delete') {
                            await _deleteExam(context, ref, exam);
                          }
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(
                            value: 'edit',
                            child: Text('Edit details'),
                          ),
                          PopupMenuItem(
                            value: 'questions',
                            child: Text('Manage questions'),
                          ),
                          PopupMenuItem(value: 'delete', child: Text('Delete')),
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

  Future<void> _editExam(
    BuildContext context,
    WidgetRef ref,
    Exam? exam,
  ) async {
    final draft = await showDialog<_ExamDraft>(
      context: context,
      builder: (_) => _ExamEditorDialog(exam: exam),
    );
    if (draft == null || !context.mounted) return;
    final repository = ref.read(examRepositoryProvider);
    if (exam == null) {
      await repository.createExam(
        courseId: courseId,
        title: draft.title,
        durationMinutes: draft.durationMinutes,
        passingScore: draft.passingScore,
      );
    } else {
      await repository.updateExam(
        exam: exam,
        title: draft.title,
        durationMinutes: draft.durationMinutes,
        passingScore: draft.passingScore,
      );
    }
    ref.invalidate(_teacherExamsProvider(courseId));
  }

  Future<void> _deleteExam(
    BuildContext context,
    WidgetRef ref,
    Exam exam,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete exam?'),
        content: Text(
          'This will delete "${exam.title}" and all of its questions.',
        ),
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
    if (confirmed != true) return;
    await ref.read(examRepositoryProvider).deleteExam(exam.id);
    ref.invalidate(_teacherExamsProvider(courseId));
  }

  Future<void> _editQuestions(
    BuildContext context,
    WidgetRef ref,
    Exam exam,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (_) => _QuestionManagerDialog(exam: exam),
    );
  }
}

final _teacherExamsProvider = StreamProvider.family<List<Exam>, String>((
  ref,
  courseId,
) {
  return ref.read(examRepositoryProvider).watchCourseExams(courseId);
});

class _ExamDraft {
  const _ExamDraft({
    required this.title,
    required this.durationMinutes,
    required this.passingScore,
  });

  final String title;
  final int durationMinutes;
  final int passingScore;
}

class _ExamEditorDialog extends StatefulWidget {
  const _ExamEditorDialog({required this.exam});

  final Exam? exam;

  @override
  State<_ExamEditorDialog> createState() => _ExamEditorDialogState();
}

class _ExamEditorDialogState extends State<_ExamEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _duration;
  late final TextEditingController _passing;

  @override
  void initState() {
    super.initState();
    _title = TextEditingController(text: widget.exam?.title ?? '');
    _duration = TextEditingController(
      text: (widget.exam?.durationMinutes ?? 30).toString(),
    );
    _passing = TextEditingController(
      text: (widget.exam?.passingScore ?? 60).toString(),
    );
  }

  @override
  void dispose() {
    _title.dispose();
    _duration.dispose();
    _passing.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.exam == null ? 'Create exam' : 'Edit exam'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _title,
              decoration: const InputDecoration(labelText: 'Exam title'),
              maxLength: 120,
              validator: (value) =>
                  value == null || value.trim().isEmpty ? 'Required' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _duration,
              decoration: const InputDecoration(
                labelText: 'Duration (minutes)',
              ),
              keyboardType: TextInputType.number,
              validator: _durationValidator,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _passing,
              decoration: const InputDecoration(labelText: 'Passing score (%)'),
              keyboardType: TextInputType.number,
              validator: _passingValidator,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Save')),
      ],
    );
  }

  String? _durationValidator(String? value) {
    final duration = int.tryParse(value ?? '');
    if (duration == null || duration < 1 || duration > 300) {
      return 'Enter 1 to 300 minutes';
    }
    return null;
  }

  String? _passingValidator(String? value) {
    final passing = int.tryParse(value ?? '');
    if (passing == null || passing < 1 || passing > 100) {
      return 'Enter 1 to 100';
    }
    return null;
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(
      context,
      _ExamDraft(
        title: _title.text.trim(),
        durationMinutes: int.parse(_duration.text),
        passingScore: int.parse(_passing.text),
      ),
    );
  }
}

class _QuestionManagerDialog extends ConsumerWidget {
  const _QuestionManagerDialog({required this.exam});

  final Exam exam;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final questions = ref.watch(_questionsProvider(exam.id));
    return AlertDialog(
      title: Text('Questions - ${exam.title}'),
      content: SizedBox(
        width: 560,
        height: 460,
        child: questions.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) =>
              const Center(child: Text('Questions could not be loaded.')),
          data: (items) => items.isEmpty
              ? const EmptyStateView(
                  icon: Icons.help_outline_rounded,
                  title: 'No questions yet',
                  message: 'Add your first multiple-choice question below.',
                )
              : ListView.separated(
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (_, index) {
                    final question = items[index];
                    final correctIndex = question.correctIndex;
                    return Container(
                      padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceSoft,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${index + 1}. ${question.question}',
                                  style: const TextStyle(
                                    color: AppColors.headingInk,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  correctIndex == null
                                      ? 'Answer key unavailable'
                                      : 'Answer ${correctIndex + 1}: '
                                            '${question.options[correctIndex]}',
                                  style: const TextStyle(
                                    color: AppColors.success,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Delete question',
                            onPressed: () async {
                              await ref
                                  .read(examRepositoryProvider)
                                  .deleteQuestion(
                                    examId: exam.id,
                                    questionId: question.id,
                                  );
                              ref.invalidate(_questionsProvider(exam.id));
                            },
                            icon: const Icon(Icons.delete_outline_rounded),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
        FilledButton(
          onPressed: () async {
            await _addQuestion(context, ref);
            ref.invalidate(_questionsProvider(exam.id));
          },
          child: const Text('Add question'),
        ),
      ],
    );
  }

  Future<void> _addQuestion(BuildContext context, WidgetRef ref) async {
    final draft = await showDialog<_QuestionDraft>(
      context: context,
      builder: (_) => const _QuestionEditorDialog(),
    );
    if (draft == null) return;
    await ref
        .read(examRepositoryProvider)
        .saveQuestion(
          examId: exam.id,
          question: draft.question,
          options: draft.options,
          correctIndex: draft.correctIndex,
        );
  }
}

final _questionsProvider = StreamProvider.family<List<ExamQuestion>, String>((
  ref,
  examId,
) {
  return ref.read(examRepositoryProvider).watchQuestions(examId);
});

class _QuestionDraft {
  const _QuestionDraft({
    required this.question,
    required this.options,
    required this.correctIndex,
  });

  final String question;
  final List<String> options;
  final int correctIndex;
}

class _QuestionEditorDialog extends StatefulWidget {
  const _QuestionEditorDialog();

  @override
  State<_QuestionEditorDialog> createState() => _QuestionEditorDialogState();
}

class _QuestionEditorDialogState extends State<_QuestionEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  final _question = TextEditingController();
  final _options = List.generate(4, (_) => TextEditingController());
  int _correctIndex = 0;

  @override
  void dispose() {
    _question.dispose();
    for (final option in _options) {
      option.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add question'),
      content: SizedBox(
        width: 560,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _question,
                  decoration: const InputDecoration(labelText: 'Question'),
                  maxLines: 2,
                  validator: (value) =>
                      value == null || value.trim().isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 12),
                RadioGroup<int>(
                  groupValue: _correctIndex,
                  onChanged: (value) {
                    setState(() => _correctIndex = value ?? 0);
                  },
                  child: Column(
                    children: [
                      for (var index = 0; index < _options.length; index++)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: RadioListTile<int>(
                            contentPadding: EdgeInsets.zero,
                            value: index,
                            title: TextFormField(
                              controller: _options[index],
                              decoration: InputDecoration(
                                labelText: 'Option ${index + 1}',
                              ),
                              validator: (value) =>
                                  value == null || value.trim().isEmpty
                                  ? 'Required'
                                  : null,
                            ),
                          ),
                        ),
                    ],
                  ),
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
        FilledButton(onPressed: _submit, child: const Text('Add')),
      ],
    );
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(
      context,
      _QuestionDraft(
        question: _question.text,
        options: _options.map((controller) => controller.text).toList(),
        correctIndex: _correctIndex,
      ),
    );
  }
}
