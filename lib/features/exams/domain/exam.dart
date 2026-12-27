import 'package:cloud_firestore/cloud_firestore.dart';

class Exam {
  const Exam({
    required this.id,
    required this.courseId,
    required this.title,
    required this.durationMinutes,
    required this.passingScore,
  });

  final String id;
  final String courseId;
  final String title;
  final int durationMinutes;
  final int passingScore;

  factory Exam.fromSnapshot(DocumentSnapshot<Map<String, dynamic>> snapshot) {
    final data = snapshot.data();
    if (data == null ||
        data['courseId'] is! String ||
        data['title'] is! String ||
        data['durationMinutes'] is! int ||
        data['passingScore'] is! int) {
      throw const FormatException('The exam data is invalid.');
    }
    return Exam(
      id: snapshot.id,
      courseId: data['courseId'] as String,
      title: data['title'] as String,
      durationMinutes: data['durationMinutes'] as int,
      passingScore: data['passingScore'] as int,
    );
  }

  factory Exam.fromJson(Map<String, dynamic> data) {
    final id = data['id'];
    final courseId = data['courseId'];
    final title = data['title'];
    final durationMinutes = data['durationMinutes'];
    final passingScore = data['passingScore'];
    if (id is! String ||
        courseId is! String ||
        title is! String ||
        durationMinutes is! int ||
        passingScore is! int) {
      throw const FormatException('The exam data is invalid.');
    }
    return Exam(
      id: id,
      courseId: courseId,
      title: title,
      durationMinutes: durationMinutes,
      passingScore: passingScore,
    );
  }
}

class ExamQuestion {
  const ExamQuestion({
    required this.id,
    required this.question,
    required this.options,
    this.correctIndex,
  });

  final String id;
  final String question;
  final List<String> options;
  final int? correctIndex;

  factory ExamQuestion.fromSnapshot(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data();
    if (data == null ||
        data['question'] is! String ||
        data['options'] is! List ||
        data['correctIndex'] is! int) {
      throw const FormatException('The exam question is invalid.');
    }
    return ExamQuestion(
      id: snapshot.id,
      question: data['question'] as String,
      options: (data['options'] as List).cast<String>(),
      correctIndex: data['correctIndex'] as int,
    );
  }

  factory ExamQuestion.fromJson(Map<String, dynamic> data) {
    final id = data['id'];
    final question = data['question'];
    final options = data['options'];
    final correctIndex = data['correctIndex'];
    if (id is! String ||
        question is! String ||
        options is! List ||
        options.any((option) => option is! String) ||
        (correctIndex != null && correctIndex is! int)) {
      throw const FormatException('The exam question is invalid.');
    }
    return ExamQuestion(
      id: id,
      question: question,
      options: List<String>.unmodifiable(options.cast<String>()),
      correctIndex: correctIndex,
    );
  }
}

class ExamResult {
  const ExamResult({required this.score, required this.passed});

  final int score;
  final bool passed;

  factory ExamResult.fromJson(Map<String, dynamic> data) {
    final score = data['score'];
    final passed = data['passed'];
    if (score is! int || passed is! bool) {
      throw const FormatException('The exam result is invalid.');
    }
    return ExamResult(score: score, passed: passed);
  }
}
