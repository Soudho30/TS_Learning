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
}

class ExamQuestion {
  const ExamQuestion({
    required this.id,
    required this.question,
    required this.options,
    required this.correctIndex,
  });

  final String id;
  final String question;
  final List<String> options;
  final int correctIndex;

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
}
