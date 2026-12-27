import 'package:cloud_firestore/cloud_firestore.dart';

class Lesson {
  const Lesson({
    required this.id,
    required this.courseId,
    required this.title,
    required this.description,
    required this.order,
    required this.videoUrl,
    required this.resourceUrls,
  });

  final String id;
  final String courseId;
  final String title;
  final String description;
  final int order;
  final String? videoUrl;
  final List<String> resourceUrls;

  factory Lesson.fromSnapshot(
    String courseId,
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data();
    if (data == null) {
      throw const FormatException('The lesson data is missing.');
    }

    final title = data['title'];
    final description = data['description'];
    final order = data['order'];
    final videoUrl = data['videoURL'];
    final resources = data['resourceURLs'];

    if (title is! String ||
        description is! String ||
        order is! int ||
        resources is! List ||
        resources.any((resource) => resource is! String)) {
      throw const FormatException('The lesson data is invalid.');
    }
    if (videoUrl != null && videoUrl is! String) {
      throw const FormatException('The lesson video URL is invalid.');
    }

    return Lesson(
      id: snapshot.id,
      courseId: courseId,
      title: title,
      description: description,
      order: order,
      videoUrl: videoUrl,
      resourceUrls: List<String>.unmodifiable(resources.cast<String>()),
    );
  }

  factory Lesson.fromJson(Map<String, dynamic> data) {
    final id = data['id'];
    final courseId = data['courseId'];
    final title = data['title'];
    final description = data['description'];
    final order = data['order'];
    final videoUrl = data['videoUrl'];
    final resources = data['resourceUrls'];
    if (id is! String ||
        courseId is! String ||
        title is! String ||
        description is! String ||
        order is! int ||
        resources is! List ||
        resources.any((resource) => resource is! String) ||
        (videoUrl != null && videoUrl is! String)) {
      throw const FormatException('The lesson data is invalid.');
    }
    return Lesson(
      id: id,
      courseId: courseId,
      title: title,
      description: description,
      order: order,
      videoUrl: videoUrl,
      resourceUrls: List<String>.unmodifiable(resources.cast<String>()),
    );
  }
}
