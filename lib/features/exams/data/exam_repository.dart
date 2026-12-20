import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../domain/exam.dart';

class ExamRepository {
  ExamRepository({required this.firestore, required this.auth});

  final FirebaseFirestore firestore;
  final FirebaseAuth auth;

  String get _uid {
    final uid = auth.currentUser?.uid;
    if (uid == null) throw StateError('Sign in to continue.');
    return uid;
  }

  Stream<List<Exam>> watchCourseExams(String courseId) {
    return firestore
        .collection('exams')
        .where('courseId', isEqualTo: courseId)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map(Exam.fromSnapshot).toList());
  }

  Stream<List<ExamQuestion>> watchQuestions(String examId) {
    return firestore
        .collection('exams')
        .doc(examId)
        .collection('questions')
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map(ExamQuestion.fromSnapshot).toList());
  }

  Future<void> submitAttempt({
    required String examId,
    required String courseId,
    required int score,
  }) async {
    await firestore.collection('exam_attempts').doc('${_uid}_$examId').set({
      'attemptId': '${_uid}_$examId',
      'studentId': _uid,
      'courseId': courseId,
      'examId': examId,
      'score': score,
      'submittedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<String> createExam({
    required String courseId,
    required String title,
    required int durationMinutes,
    required int passingScore,
  }) async {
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
    await firestore.collection('exams').doc(exam.id).update({
      'title': title.trim(),
      'durationMinutes': durationMinutes,
      'passingScore': passingScore,
    });
  }

  Future<void> deleteExam(String examId) async {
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
    await firestore
        .collection('exams')
        .doc(examId)
        .collection('questions')
        .doc(questionId)
        .delete();
  }
}
