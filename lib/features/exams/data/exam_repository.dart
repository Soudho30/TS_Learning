import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../domain/exam.dart';

class ExamRepository {
  ExamRepository({required this.firestore, required this.auth, this.api});

  final FirebaseFirestore firestore;
  final FirebaseAuth auth;
  final ApiClient? api;

  String get _uid {
    final uid = auth.currentUser?.uid;
    if (uid == null) throw StateError('Sign in to continue.');
    return uid;
  }

  Stream<List<Exam>> watchCourseExams(String courseId) {
    if (usePostgresBackend) {
      return api!.poll(
        () async => _parseList(
          await api!.getJson('/v1/courses/$courseId/exams'),
          Exam.fromJson,
        ),
      );
    }
    return firestore
        .collection('exams')
        .where('courseId', isEqualTo: courseId)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map(Exam.fromSnapshot).toList());
  }

  Stream<List<ExamQuestion>> watchQuestions(String examId) {
    if (usePostgresBackend) {
      return api!.poll(
        () async => _parseList(
          await api!.getJson('/v1/exams/$examId/questions'),
          ExamQuestion.fromJson,
        ),
      );
    }
    return firestore
        .collection('exams')
        .doc(examId)
        .collection('questions')
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map(ExamQuestion.fromSnapshot).toList());
  }

  Future<ExamResult> submitAttempt({
    required String examId,
    required String courseId,
    required int passingScore,
    required Map<String, int> answers,
  }) async {
    if (usePostgresBackend) {
      final result = await api!.postJson(
        '/v1/exams/$examId/attempts',
        {'answers': answers},
      );
      return ExamResult.fromJson(_object(result));
    }
    final questions = await firestore
        .collection('exams')
        .doc(examId)
        .collection('questions')
        .get();
    if (questions.docs.isEmpty || answers.length != questions.docs.length) {
      throw const FormatException('Answer every exam question before submitting.');
    }
    var correct = 0;
    for (final question in questions.docs) {
      final correctIndex = question.data()['correctIndex'];
      if (correctIndex is! int) {
        throw const FormatException('The exam answer key is invalid.');
      }
      if (answers[question.id] == correctIndex) correct++;
    }
    final score = ((correct / questions.docs.length) * 100).round();
    await firestore.collection('exam_attempts').doc('${_uid}_$examId').set({
      'attemptId': '${_uid}_$examId',
      'studentId': _uid,
      'courseId': courseId,
      'examId': examId,
      'score': score,
      'submittedAt': FieldValue.serverTimestamp(),
    });
    return ExamResult(score: score, passed: score >= passingScore);
  }

  Future<String> createExam({
    required String courseId,
    required String title,
    required int durationMinutes,
    required int passingScore,
  }) async {
    if (usePostgresBackend) {
      final result = await api!.postJson('/v1/courses/$courseId/exams', {
        'title': title,
        'durationMinutes': durationMinutes,
        'passingScore': passingScore,
      });
      return _object(result)['id'] as String;
    }
    final reference = firestore.collection('exams').doc();
    await reference.set({
      'examId': reference.id,
      'courseId': courseId,
      'title': title.trim(),
      'durationMinutes': durationMinutes,
      'passingScore': passingScore,
    });
    return reference.id;
  }

  Future<void> updateExam({
    required Exam exam,
    required String title,
    required int durationMinutes,
    required int passingScore,
  }) async {
    if (usePostgresBackend) {
      await api!.patchJson('/v1/exams/${exam.id}', {
        'title': title,
        'durationMinutes': durationMinutes,
        'passingScore': passingScore,
      });
      return;
    }
    await firestore.collection('exams').doc(exam.id).update({
      'title': title.trim(),
      'durationMinutes': durationMinutes,
      'passingScore': passingScore,
    });
  }

  Future<void> deleteExam(String examId) async {
    if (usePostgresBackend) {
      await api!.delete('/v1/exams/$examId');
      return;
    }
    final examRef = firestore.collection('exams').doc(examId);
    final questions = await examRef.collection('questions').get();
    final batch = firestore.batch();
    for (final question in questions.docs) {
      batch.delete(question.reference);
    }
    batch.delete(examRef);
    await batch.commit();
  }

  Future<void> saveQuestion({
    required String examId,
    String? questionId,
    required String question,
    required List<String> options,
    required int correctIndex,
  }) async {
    if (usePostgresBackend) {
      final payload = {
        'question': question.trim(),
        'options': options.map((option) => option.trim()).toList(),
        'correctIndex': correctIndex,
      };
      final path = '/v1/exams/$examId/questions';
      if (questionId == null) {
        await api!.postJson(path, payload);
      } else {
        await api!.patchJson('$path/$questionId', payload);
      }
      return;
    }
    final questions = firestore
        .collection('exams')
        .doc(examId)
        .collection('questions');
    final reference =
        questionId == null ? questions.doc() : questions.doc(questionId);
    await reference.set({
      'questionId': reference.id,
      'question': question.trim(),
      'options': options.map((option) => option.trim()).toList(),
      'correctIndex': correctIndex,
    });
  }

  Future<void> deleteQuestion({
    required String examId,
    required String questionId,
  }) async {
    if (usePostgresBackend) {
      await api!.delete('/v1/exams/$examId/questions/$questionId');
      return;
    }
    await firestore
        .collection('exams')
        .doc(examId)
        .collection('questions')
        .doc(questionId)
        .delete();
  }
}

Map<String, dynamic> _object(Object? value) {
  if (value is Map<String, dynamic>) return value;
  throw const FormatException('The API returned invalid data.');
}

List<T> _parseList<T>(
  Object? value,
  T Function(Map<String, dynamic>) parse,
) {
  if (value is! List) {
    throw const FormatException('The API returned invalid list data.');
  }
  return value.map((item) => parse(_object(item))).toList();
}
