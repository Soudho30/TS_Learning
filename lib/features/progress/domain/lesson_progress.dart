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

  factory LessonProgress.fromJson(Map<String, dynamic> data) {
    final id = data['id'];
    final studentId = data['studentId'];
    final courseId = data['courseId'];
    final lessonId = data['lessonId'];
    final completed = data['completed'];
    if (id is! String ||
        studentId is! String ||
        courseId is! String ||
        lessonId is! String ||
        completed is! bool) {
      throw const FormatException('The lesson progress data is invalid.');
    }
    return LessonProgress(
      id: id,
      studentId: studentId,
      courseId: courseId,
      lessonId: lessonId,
      completed: completed,
      completedAt: _dateTimeOrNull(data['completedAt']),
    );
  }
}

DateTime? _dateTimeOrNull(Object? value) {
  if (value is Timestamp) return value.toDate();
  if (value is String) return DateTime.tryParse(value);
  return null;
}
