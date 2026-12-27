import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/network/api_client.dart';
import '../../../core/providers/firebase_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_widgets.dart';
import '../domain/exam.dart';

class ExamScreen extends ConsumerStatefulWidget {
  const ExamScreen({required this.courseId, required this.exam, super.key});

  final String courseId;
  final Exam exam;

  @override
  ConsumerState<ExamScreen> createState() => _ExamScreenState();
}

class _ExamScreenState extends ConsumerState<ExamScreen> {
  final Map<String, int> _answers = {};

  @override
  Widget build(BuildContext context) {
    final repository = ref.watch(examRepositoryProvider);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: Text(widget.exam.title)),
      body: ResponsiveContent(
        child: StreamBuilder<List<ExamQuestion>>(
          stream: repository.watchQuestions(widget.exam.id),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const EmptyStateView(
                icon: Icons.wifi_off_rounded,
                title: 'Exam unavailable',
                message: 'The exam could not be loaded.',
              );
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final questions = snapshot.data!;
            if (questions.isEmpty) {
              return const EmptyStateView(
                icon: Icons.quiz_outlined,
                title: 'No questions yet',
                message: 'This exam has no questions.',
              );
            }
            final progress = _answers.length / questions.length;
            final readyToSubmit = _answers.length == questions.length;

            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                ModernPanelCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          StatusPill(
                            label: '${widget.exam.durationMinutes} min',
                            icon: Icons.schedule_rounded,
                          ),
                          const SizedBox(width: 8),
                          StatusPill(
                            label: 'Pass: ${widget.exam.passingScore}%',
                            backgroundColor: AppColors.purpleBg,
                            foregroundColor: AppColors.linkPurple,
                          ),
                          const Spacer(),
                          Text(
                            '${_answers.length}/${questions.length}',
                            style: const TextStyle(
                              color: AppColors.headingInk,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 7,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                for (var i = 0; i < questions.length; i++) ...[
                  ModernPanelCard(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                color: AppColors.infoBg,
                                borderRadius: BorderRadius.circular(9),
                              ),
                              child: Center(
                                child: Text(
                                  '${i + 1}',
                                  style: const TextStyle(
                                    color: AppColors.primaryBlue,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13.5,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                questions[i].question,
                                style: const TextStyle(
                                  color: AppColors.headingInk,
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w700,
                                  height: 1.35,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        RadioGroup<int>(
                          groupValue: _answers[questions[i].id],
                          onChanged: (value) {
                            if (value == null) return;
                            setState(() => _answers[questions[i].id] = value);
                          },
                          child: Column(
                            children: [
                              for (
                                var option = 0;
                                option < questions[i].options.length;
                                option++
                              ) ...[
                                Container(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  decoration: BoxDecoration(
                                    color: _answers[questions[i].id] == option
                                        ? AppColors.infoBg
                                        : AppColors.surfaceSoft,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: _answers[questions[i].id] == option
                                          ? AppColors.primaryBlue
                                          : AppColors.border,
                                      width: _answers[questions[i].id] == option
                                          ? 1.4
                                          : 1,
                                    ),
                                  ),
                                  child: RadioListTile<int>(
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                    ),
                                    title: Text(
                                      questions[i].options[option],
                                      style: const TextStyle(
                                        color: AppColors.headingInk,
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    value: option,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
                GradientPillButton(
                  label: 'Submit exam',
                  leadingIcon: Icons.check_circle_outline_rounded,
                  onPressed: !readyToSubmit
                      ? null
                      : () async {
                          late final ExamResult result;
                          try {
                            result = await repository.submitAttempt(
                              examId: widget.exam.id,
                              courseId: widget.courseId,
                              passingScore: widget.exam.passingScore,
                              answers: Map<String, int>.unmodifiable(_answers),
                            );
                          } on ApiException catch (error) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(error.message)),
                              );
                            }
                            return;
                          } on FirebaseAuthException catch (error) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    error.message ??
                                        'Please sign in again to submit.',
                                  ),
                                ),
                              );
                            }
                            return;
                          } on FirebaseException {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('The exam could not be saved.'),
                                ),
                              );
                            }
                            return;
                          } on FormatException catch (error) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(error.message)),
                              );
                            }
                            return;
                          }
                          if (!context.mounted) return;
                          showDialog<void>(
                            context: context,
                            builder: (_) => AlertDialog(
                              title: Text(
                                result.passed
                                    ? 'Congratulations!'
                                    : 'Exam submitted',
                              ),
                              content: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  SoftIconBadge(
                                    icon: result.passed
                                        ? Icons.emoji_events_rounded
                                        : Icons.info_outline_rounded,
                                    size: 62,
                                    iconSize: 32,
                                    radius: 20,
                                    backgroundColor: result.passed
                                        ? AppColors.successBg
                                        : AppColors.warningBg,
                                    iconColor: result.passed
                                        ? AppColors.success
                                        : AppColors.warning,
                                  ),
                                  const SizedBox(height: 14),
                                  Text(
                                    '${result.score}%',
                                    style: const TextStyle(
                                      color: AppColors.headingInk,
                                      fontSize: 34,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    result.passed
                                        ? 'You passed.'
                                        : 'You did not meet the passing score.',
                                    style: const TextStyle(
                                      color: AppColors.mutedInk,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              ),
                              actions: [
                                FilledButton(
                                  onPressed: () => Navigator.pop(context),
                                  child: const Text('Close'),
                                ),
                              ],
                            ),
                          );
                        },
                ),
                const SizedBox(height: 24),
              ],
            );
          },
        ),
      ),
    );
  }
}
