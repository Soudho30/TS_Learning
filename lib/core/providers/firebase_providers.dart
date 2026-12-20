import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/data/firebase_auth_repository.dart';
import '../../features/auth/domain/app_user.dart';
import '../../features/auth/domain/auth_repository.dart';
import '../../features/courses/data/course_repository.dart';
import '../../features/courses/domain/course.dart';
import '../../features/courses/domain/lesson.dart';
import '../../features/enrollment/domain/enrollment.dart';
import '../../features/progress/domain/lesson_progress.dart';
import '../../features/notifications/data/firestore_notification_repository.dart';
import '../../features/notifications/domain/app_notification.dart';
import '../../features/notifications/domain/notification_repository.dart';
import '../../features/exams/data/exam_repository.dart';

final firebaseAuthProvider = Provider<FirebaseAuth>(
  (ref) => FirebaseAuth.instance,
);

final firestoreProvider = Provider<FirebaseFirestore>(
  (ref) => FirebaseFirestore.instance,
);

final firebaseStorageProvider = Provider<FirebaseStorage>(
  (ref) => FirebaseStorage.instance,
);

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return FirebaseAuthRepository(
    auth: ref.watch(firebaseAuthProvider),
    firestore: ref.watch(firestoreProvider),
  );
});

final currentAppUserProvider = StreamProvider<AppUser?>((ref) {
  return ref.watch(authRepositoryProvider).watchUser();
});

final courseRepositoryProvider = Provider<CourseRepository>((ref) {
  return CourseRepository(
    firestore: ref.watch(firestoreProvider),
    auth: ref.watch(firebaseAuthProvider),
    storage: ref.watch(firebaseStorageProvider),
  );
});

final publishedCoursesProvider = StreamProvider<List<Course>>((ref) {
  return ref.watch(courseRepositoryProvider).watchPublishedCourses();
});

final teacherCoursesProvider = StreamProvider.family<List<Course>, String>((
  ref,
  teacherId,
) {
  return ref.watch(courseRepositoryProvider).watchTeacherCourses(teacherId);
});

final courseProvider = FutureProvider.family<Course, String>((ref, courseId) {
  return ref.watch(courseRepositoryProvider).getCourse(courseId);
});

final courseLessonsProvider = StreamProvider.family<List<Lesson>, String>((
  ref,
  courseId,
) {
  return ref.watch(courseRepositoryProvider).watchLessons(courseId);
});

final courseEnrollmentProvider = StreamProvider.family<Enrollment?, String>((
  ref,
  courseId,
) {
  return ref.watch(courseRepositoryProvider).watchEnrollment(courseId);
});

final studentEnrollmentsProvider = StreamProvider<List<Enrollment>>((ref) {
  return ref.watch(courseRepositoryProvider).watchStudentEnrollments();
});

final courseProgressProvider =
    StreamProvider.family<List<LessonProgress>, String>((ref, courseId) {
      return ref.watch(courseRepositoryProvider).watchProgress(courseId);
    });

final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  return FirestoreNotificationRepository(
    firestore: ref.watch(firestoreProvider),
    auth: ref.watch(firebaseAuthProvider),
  );
});

final notificationsProvider = StreamProvider<List<AppNotification>>((ref) {
  return ref.watch(notificationRepositoryProvider).watchForCurrentUser();
});

final examRepositoryProvider = Provider<ExamRepository>((ref) {
  return ExamRepository(
    firestore: ref.watch(firestoreProvider),
    auth: ref.watch(firebaseAuthProvider),
  );
});
