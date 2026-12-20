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
}
