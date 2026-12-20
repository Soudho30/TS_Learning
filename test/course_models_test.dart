import 'package:flutter_test/flutter_test.dart';
import 'package:ts_learning/features/auth/domain/app_user.dart';
import 'package:ts_learning/features/courses/domain/course.dart';

void main() {
  group('Course roles and status', () {
    test('parses supported persisted role and status values', () {
      expect(UserRole.fromValue('student'), UserRole.student);
      expect(UserRole.fromValue('teacher'), UserRole.teacher);
      expect(UserRole.fromValue('admin'), UserRole.admin);
      expect(CourseStatus.fromValue('draft'), CourseStatus.draft);
      expect(CourseStatus.fromValue('published'), CourseStatus.published);
      expect(CourseStatus.fromValue('unpublished'), CourseStatus.unpublished);
    });

    test('rejects unknown persisted role and course status values', () {
      expect(() => UserRole.fromValue('owner'), throwsFormatException);
      expect(() => CourseStatus.fromValue('archived'), throwsFormatException);
    });

    test('derives free access from a zero price', () {
      final freeCourse = Course(
        id: 'free',
        teacherId: 'teacher',
        teacherName: 'Teacher',
        title: 'Free course',
        description: 'Description',
        category: 'General',
        price: 0,
        status: CourseStatus.published,
        thumbnailUrl: null,
        createdAt: null,
        updatedAt: null,
      );
      final paidCourse = Course(
        id: 'paid',
        teacherId: 'teacher',
        teacherName: 'Teacher',
        title: 'Paid course',
        description: 'Description',
        category: 'General',
        price: 10,
        status: CourseStatus.published,
        thumbnailUrl: null,
        createdAt: null,
        updatedAt: null,
      );

      expect(freeCourse.isFree, isTrue);
      expect(paidCourse.isFree, isFalse);
    });
  });
}
