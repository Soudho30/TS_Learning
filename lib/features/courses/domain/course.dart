import 'package:cloud_firestore/cloud_firestore.dart';

enum CourseStatus {
  draft,
  published,
  unpublished;

  static CourseStatus fromValue(Object? value) {
    return switch (value) {
      'draft' => CourseStatus.draft,
      'published' => CourseStatus.published,
      'unpublished' => CourseStatus.unpublished,
      _ => throw FormatException('Unsupported course status: $value'),
    };
  }
}

class Course {
  const Course({
    required this.id,
    required this.teacherId,
    required this.teacherName,
    required this.title,
    required this.description,
    required this.category,
    required this.price,
    required this.status,
    required this.thumbnailUrl,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String teacherId;
  final String teacherName;
  final String title;
  final String description;
  final String category;
  final double price;
  final CourseStatus status;
  final String? thumbnailUrl;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isFree => price == 0;

  factory Course.fromSnapshot(DocumentSnapshot<Map<String, dynamic>> snapshot) {
    final data = snapshot.data();
    if (data == null) {
      throw const FormatException('The course data is missing.');
    }

    final teacherId = data['teacherId'];
    final teacherName = data['teacherName'];
    final title = data['title'];
    final description = data['description'];
    final category = data['category'];
    final price = data['price'];
    final thumbnailUrl = data['thumbnailURL'];

    if (teacherId is! String ||
        teacherName is! String ||
        title is! String ||
        description is! String ||
        category is! String ||
        price is! num) {
      throw const FormatException('The course data is invalid.');
    }
    if (thumbnailUrl != null && thumbnailUrl is! String) {
      throw const FormatException('The course thumbnail URL is invalid.');
    }

    return Course(
      id: snapshot.id,
      teacherId: teacherId,
      teacherName: teacherName,
      title: title,
      description: description,
      category: category,
      price: price.toDouble(),
      status: CourseStatus.fromValue(data['status']),
      thumbnailUrl: thumbnailUrl,
      createdAt: _dateTimeOrNull(data['createdAt'], 'creation date'),
      updatedAt: _dateTimeOrNull(data['updatedAt'], 'updated date'),
    );
  }

  factory Course.fromJson(Map<String, dynamic> data) {
    final id = data['id'];
    final teacherId = data['teacherId'];
    final teacherName = data['teacherName'];
    final title = data['title'];
    final description = data['description'];
    final category = data['category'];
    final price = data['price'];
    final thumbnailUrl = data['thumbnailUrl'];
    if (id is! String ||
        teacherId is! String ||
        teacherName is! String ||
        title is! String ||
        description is! String ||
        category is! String ||
        price is! num ||
        (thumbnailUrl != null && thumbnailUrl is! String)) {
      throw const FormatException('The course data is invalid.');
    }
    return Course(
      id: id,
      teacherId: teacherId,
      teacherName: teacherName,
      title: title,
      description: description,
      category: category,
      price: price.toDouble(),
      status: CourseStatus.fromValue(data['status']),
      thumbnailUrl: thumbnailUrl,
      createdAt: _dateTimeOrNull(data['createdAt'], 'creation date'),
      updatedAt: _dateTimeOrNull(data['updatedAt'], 'updated date'),
    );
  }
}

DateTime? _dateTimeOrNull(Object? value, String field) {
  if (value == null) return null;
  if (value is Timestamp) return value.toDate();
  if (value is String) {
    final date = DateTime.tryParse(value);
    if (date != null) return date;
  }
  throw FormatException('The course $field is invalid.');
}
