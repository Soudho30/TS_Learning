import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../domain/live_stream.dart';

class LiveStreamRepository {
  const LiveStreamRepository({
    required this.firestore,
    required this.auth,
    this.api,
  });

  final FirebaseFirestore firestore;
  final FirebaseAuth auth;
  final ApiClient? api;

  Stream<List<LiveStream>> watch({required bool teacherMode}) {
    if (usePostgresBackend) {
      return api!.poll(() async {
        final value = await api!.getJson('/v1/live-streams');
        if (value is! List) {
          throw const FormatException('The API returned invalid live streams.');
        }
        return value.map((item) => LiveStream.fromJson(_object(item))).toList();
      });
    }

    var query = firestore
        .collection('live_streams')
        .where('isLive', isEqualTo: true);
    if (teacherMode && auth.currentUser != null) {
      query = firestore
          .collection('live_streams')
          .where('teacherId', isEqualTo: auth.currentUser!.uid);
    }
    return query.snapshots().map(
      (snapshot) => snapshot.docs.map(LiveStream.fromSnapshot).toList(),
    );
  }

  Future<void> create({
    required String title,
    required String youtubeUrl,
    required bool isLive,
  }) async {
    if (usePostgresBackend) {
      await api!.postJson('/v1/live-streams', {
        'title': title,
        'youtubeUrl': youtubeUrl,
        'isLive': isLive,
      });
      return;
    }
    final uid = auth.currentUser?.uid;
    if (uid == null) throw StateError('Sign in to create a live stream.');
    final now = FieldValue.serverTimestamp();
    await firestore.collection('live_streams').add({
      'teacherId': uid,
      'title': title,
      'youtubeUrl': youtubeUrl,
      'isLive': isLive,
      'createdAt': now,
      'updatedAt': now,
    });
  }

  Future<void> update(
    LiveStream stream, {
    required String title,
    required String youtubeUrl,
    required bool isLive,
  }) async {
    if (usePostgresBackend) {
      await api!.patchJson('/v1/live-streams/${stream.id}', {
        'title': title,
        'youtubeUrl': youtubeUrl,
        'isLive': isLive,
      });
      return;
    }
    await firestore.collection('live_streams').doc(stream.id).update({
      'title': title,
      'youtubeUrl': youtubeUrl,
      'isLive': isLive,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> delete(String streamId) async {
    if (usePostgresBackend) {
      await api!.delete('/v1/live-streams/$streamId');
      return;
    }
    await firestore.collection('live_streams').doc(streamId).delete();
  }
}

Map<String, dynamic> _object(Object? value) {
  if (value is Map<String, dynamic>) return value;
  throw const FormatException('The API returned invalid live stream data.');
}
