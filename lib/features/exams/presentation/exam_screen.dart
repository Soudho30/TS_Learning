import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers/firebase_providers.dart';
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
      appBar: AppBar(title: Text(widget.exam.title)),
      body: StreamBuilder<List<ExamQuestion>>(
        stream: repository.watchQuestions(widget.exam.id),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('The exam could not be loaded.'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final questions = snapshot.data!;
          if (questions.isEmpty) {
            return const Center(child: Text('This exam has no questions.'));
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              for (var i = 0; i < questions.length; i++) ...[
                Text(
                  '${i + 1}. ${questions[i].question}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                for (var option = 0;
                    option < questions[i].options.length;
                    option++)
                  RadioGroup<int>(
                    groupValue: _answers[questions[i].id],
                    onChanged: (value) {
                      setState(() => _answers[questions[i].id] = value!);
                    },
                    child: RadioListTile<int>(
                      title: Text(questions[i].options[option]),
                      value: option,
                    ),
                  ),
                const SizedBox(height: 16),
              ],
              FilledButton(
                onPressed: _answers.length != questions.length
                    ? null
                    : () async {
                        var correct = 0;
                        for (final question in questions) {
                          if (_answers[question.id] == question.correctIndex) {
                            correct++;
                          }
                        }
                        final score =
                            ((correct / questions.length) * 100).round();
                        await repository.submitAttempt(
                          examId: widget.exam.id,
                          courseId: widget.courseId,
                          score: score,
                        );
                        if (!context.mounted) return;
                        showDialog<void>(
                          context: context,
                          builder: (_) => AlertDialog(
                            title: const Text('Exam submitted'),
                            content: Text(
                              'Your score is $score%. '
                              '${score >= widget.exam.passingScore ? 'You passed.' : 'You did not meet the passing score.'}',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context),
                                child: const Text('Close'),
                              ),
                            ],
                          ),
                        );
                      },
                child: const Text('Submit exam'),
              ),
            ],
          );
        },
      ),
    );
  }
}
