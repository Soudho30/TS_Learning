import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../enrollment/domain/enrollment.dart';
import '../../progress/domain/lesson_progress.dart';
import '../domain/course.dart';
import '../domain/course_failure.dart';
import '../domain/lesson.dart';

class CourseRepository {
  CourseRepository({
    required this.firestore,
    required this.auth,
    required this.storage,
  });

  final FirebaseFirestore firestore;
  final FirebaseAuth auth;
  final FirebaseStorage storage;

  CollectionReference<Map<String, dynamic>> get _courses =>
      firestore.collection('courses');

  CollectionReference<Map<String, dynamic>> get _enrollments =>
      firestore.collection('enrollments');

  CollectionReference<Map<String, dynamic>> get _progress =>
      firestore.collection('progress');

  String get _uid {
    final uid = auth.currentUser?.uid;
    if (uid == null) {
      throw const CourseFailure('Sign in to continue.');
    }
    return uid;
  }

  Stream<List<Course>> watchPublishedCourses() {
    return _courses
        .where('status', isEqualTo: 'published')
        .limit(100)
        .snapshots()
        .map((snapshot) {
          final courses = snapshot.docs.map(Course.fromSnapshot).toList();
          courses.sort(
            (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
          );
          return courses;
        });
  }

  Stream<List<Course>> watchTeacherCourses(String teacherId) {
    return _courses
        .where('teacherId', isEqualTo: teacherId)
        .limit(100)
        .snapshots()
        .map((snapshot) {
          final courses = snapshot.docs.map(Course.fromSnapshot).toList();
          courses.sort(
            (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
          );
          return courses;
        });
  }

  Future<Course> getCourse(String courseId) async {
    try {
      final snapshot = await _courses.doc(courseId).get();
      if (!snapshot.exists) {
        throw const CourseFailure('This course is no longer available.');
      }
      return Course.fromSnapshot(snapshot);
    } on FirebaseException catch (error) {
      throw CourseFailure(_messageFor(error));
    }
  }

  Future<String> createCourse({
    required String teacherName,
    required String title,
    required String description,
    required String category,
    required double price,
  }) async {
    try {
      final reference = _courses.doc();
      await reference.set({
        'courseId': reference.id,
        'teacherId': _uid,
        'teacherName': teacherName,
        'title': title.trim(),
        'description': description.trim(),
        'category': category.trim(),
        'price': price,
        'isFree': price == 0,
        'status': 'draft',
        'thumbnailURL': null,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return reference.id;
    } on FirebaseException catch (error) {
      throw CourseFailure(_messageFor(error));
    }
  }

  Future<void> updateCourse({
    required String courseId,
    required String teacherName,
    required String title,
    required String description,
    required String category,
    required double price,
  }) async {
    try {
      await _courses.doc(courseId).update({
        'teacherName': teacherName,
        'title': title.trim(),
        'description': description.trim(),
        'category': category.trim(),
        'price': price,
        'isFree': price == 0,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (error) {
      throw CourseFailure(_messageFor(error));
    }
  }

  Future<void> setCourseStatus(Course course, CourseStatus status) async {
    try {
      await _courses.doc(course.id).update({
        'status': status.name,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (error) {
      throw CourseFailure(_messageFor(error));
    }
  }

  Future<String> uploadThumbnail({
    required String courseId,
    required XFile image,
  }) async {
    try {
      final reference = storage.ref().child(
        'course-thumbnails/$_uid/$courseId/thumbnail',
      );
      final metadata = SettableMetadata(
        contentType: image.mimeType ?? _contentTypeFor(image.name),
      );
      await reference.putData(await image.readAsBytes(), metadata);
      final url = await reference.getDownloadURL();
      await _courses.doc(courseId).update({
        'thumbnailURL': url,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return url;
    } on FirebaseException catch (error) {
      throw CourseFailure(_messageFor(error));
    } on FormatException {
      throw const CourseFailure('The selected image could not be read.');
    } on PlatformException {
      throw const CourseFailure('The selected image could not be read.');
    }
  }

  Stream<List<Lesson>> watchLessons(String courseId) {
    return _courses.doc(courseId).collection('lessons').snapshots().map((
      snapshot,
    ) {
      final lessons = snapshot.docs
          .map((doc) => Lesson.fromSnapshot(courseId, doc))
          .toList();
      lessons.sort((a, b) => a.order.compareTo(b.order));
      return lessons;
    });
  }

  Future<void> saveLesson({
    String? lessonId,
    required String courseId,
    required String title,
    required String description,
    required int order,
    required String? videoUrl,
    required List<String> resourceUrls,
  }) async {
    try {
      final lessons = _courses.doc(courseId).collection('lessons');
      final reference = lessonId == null
          ? lessons.doc()
          : lessons.doc(lessonId);
      await reference.set({
        'lessonId': reference.id,
        'courseId': courseId,
        'title': title.trim(),
        'description': description.trim(),
        'order': order,
        'videoURL': videoUrl?.trim().isEmpty ?? true ? null : videoUrl!.trim(),
        'resourceURLs': resourceUrls,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: lessonId != null));
      await _courses.doc(courseId).update({
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (error) {
      throw CourseFailure(_messageFor(error));
    }
  }

  Future<void> deleteLesson(String courseId, String lessonId) async {
    try {
      await _courses.doc(courseId).collection('lessons').doc(lessonId).delete();
    } on FirebaseException catch (error) {
      throw CourseFailure(_messageFor(error));
    }
  }

  Future<void> moveLesson(
    String courseId,
    List<Lesson> lessons,
    int fromIndex,
    int toIndex,
  ) async {
    if (fromIndex < 0 ||
        fromIndex >= lessons.length ||
        toIndex < 0 ||
        toIndex >= lessons.length) {
      throw const CourseFailure('The lesson order is invalid.');
    }
    if (fromIndex == toIndex) return;
    final reordered = [...lessons];
    final movedLesson = reordered.removeAt(fromIndex);
    reordered.insert(toIndex, movedLesson);
    final batch = firestore.batch();
    for (var index = 0; index < reordered.length; index++) {
      batch.update(
        _courses.doc(courseId).collection('lessons').doc(reordered[index].id),
        {'order': index, 'updatedAt': FieldValue.serverTimestamp()},
      );
    }
    try {
      await batch.commit();
    } on FirebaseException catch (error) {
      throw CourseFailure(_messageFor(error));
    }
  }

  Stream<Enrollment?> watchEnrollment(String courseId) {
    return _enrollments.doc('${_uid}_$courseId').snapshots().map((snapshot) {
      if (!snapshot.exists) return null;
      return Enrollment.fromSnapshot(snapshot);
    });
  }

  Stream<List<Enrollment>> watchStudentEnrollments() {
    return _enrollments
        .where('studentId', isEqualTo: _uid)
        .limit(100)
        .snapshots()
        .map((snapshot) => snapshot.docs.map(Enrollment.fromSnapshot).toList());
  }

  Future<void> enrollFreeCourse(Course course) async {
    if (!course.isFree) {
      throw const CourseFailure(
        'Paid course enrollment is not available until payment verification '
        'is enabled.',
      );
    }
    try {
      final reference = _enrollments.doc('${_uid}_${course.id}');
      await firestore.runTransaction((transaction) async {
        final existing = await transaction.get(reference);
        if (existing.exists) return;
        transaction.set(reference, {
          'enrollmentId': reference.id,
          'studentId': _uid,
          'courseId': course.id,
          'status': 'active',
          'enrolledAt': FieldValue.serverTimestamp(),
        });
      });
    } on FirebaseException catch (error) {
      throw CourseFailure(_messageFor(error));
    }
  }

  Stream<List<LessonProgress>> watchProgress(String courseId) {
    return _progress
        .where('studentId', isEqualTo: _uid)
        .where('courseId', isEqualTo: courseId)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs.map(LessonProgress.fromSnapshot).toList(),
        );
  }

  Future<void> setLessonCompleted({
    required String courseId,
    required String lessonId,
    required bool completed,
  }) async {
    final reference = _progress.doc('${_uid}_${courseId}_$lessonId');
    try {
      await reference.set({
        'progressId': reference.id,
        'studentId': _uid,
        'courseId': courseId,
        'lessonId': lessonId,
        'completed': completed,
        'completedAt': completed ? FieldValue.serverTimestamp() : null,
      }, SetOptions(merge: true));
    } on FirebaseException catch (error) {
      throw CourseFailure(_messageFor(error));
    }
  }

  String _messageFor(FirebaseException error) {
    return switch (error.code) {
      'permission-denied' =>
        'You do not have permission to perform this action.',
      'unavailable' || 'network-request-failed' =>
        'Connection failed. Check your internet and try again.',
      'not-found' => 'This item is no longer available.',
      'storage/unauthorized' =>
        'You do not have permission to upload this image.',
      _ => 'The request could not be completed. Please try again.',
    };
  }

  String _contentTypeFor(String name) {
    final extension = name.split('.').last.toLowerCase();
    return switch (extension) {
      'png' => 'image/png',
      'webp' => 'image/webp',
      'gif' => 'image/gif',
      'heic' => 'image/heic',
      'heif' => 'image/heif',
      _ => 'image/jpeg',
    };
  }
}
