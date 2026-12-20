import 'package:cloud_firestore/cloud_firestore.dart';

class LessonProgress {
  const LessonProgress({
    required this.id,
    required this.studentId,
    required this.courseId,
    required this.lessonId,
    required this.completed,
    required this.completedAt,
  });

  final String id;
  final String studentId;
  final String courseId;
  final String lessonId;
  final bool completed;
  final DateTime? completedAt;

  factory LessonProgress.fromSnapshot(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data();
    final completedAt = data?['completedAt'];
    if (data == null ||
        data['studentId'] is! String ||
        data['courseId'] is! String ||
        data['lessonId'] is! String ||
        data['completed'] is! bool ||
        (completedAt != null && completedAt is! Timestamp)) {
      throw const FormatException('The lesson progress data is invalid.');
    }
    return LessonProgress(
      id: snapshot.id,
      studentId: data['studentId'] as String,
      courseId: data['courseId'] as String,
      lessonId: data['lessonId'] as String,
      completed: data['completed'] as bool,
      completedAt: (completedAt as Timestamp?)?.toDate(),
    );
  }
}
