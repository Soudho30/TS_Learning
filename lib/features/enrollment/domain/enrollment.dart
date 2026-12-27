import 'package:cloud_firestore/cloud_firestore.dart';

class Enrollment {
  const Enrollment({
    required this.id,
    required this.studentId,
    required this.courseId,
    required this.status,
    required this.enrolledAt,
  });

  final String id;
  final String studentId;
  final String courseId;
  final String status;
  final DateTime? enrolledAt;

  factory Enrollment.fromSnapshot(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data();
    if (data == null ||
        data['studentId'] is! String ||
        data['courseId'] is! String ||
        data['status'] is! String) {
      throw const FormatException('The enrollment data is invalid.');
    }
    final enrolledAt = data['enrolledAt'];
    if (enrolledAt != null && enrolledAt is! Timestamp) {
      throw const FormatException('The enrollment date is invalid.');
    }

    return Enrollment(
      id: snapshot.id,
      studentId: data['studentId'] as String,
      courseId: data['courseId'] as String,
      status: data['status'] as String,
      enrolledAt: (enrolledAt as Timestamp?)?.toDate(),
    );
  }

  factory Enrollment.fromJson(Map<String, dynamic> data) {
    final id = data['id'];
    final studentId = data['studentId'];
    final courseId = data['courseId'];
    final status = data['status'];
    if (id is! String ||
        studentId is! String ||
        courseId is! String ||
        status is! String) {
      throw const FormatException('The enrollment data is invalid.');
    }
    return Enrollment(
      id: id,
      studentId: studentId,
      courseId: courseId,
      status: status,
      enrolledAt: _dateTimeOrNull(data['enrolledAt']),
    );
  }
}

DateTime? _dateTimeOrNull(Object? value) {
  if (value is Timestamp) return value.toDate();
  if (value is String) return DateTime.tryParse(value);
  return null;
}
