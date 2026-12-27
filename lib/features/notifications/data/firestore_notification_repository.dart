import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../domain/app_notification.dart';
import '../domain/notification_repository.dart';

class FirestoreNotificationRepository implements NotificationRepository {
  FirestoreNotificationRepository({
    required this.firestore,
    required this.auth,
    this.api,
  });

  final FirebaseFirestore firestore;
  final FirebaseAuth auth;
  final ApiClient? api;

  @override
  Stream<List<AppNotification>> watchForCurrentUser() {
    if (usePostgresBackend) {
      return api!.poll(() async {
        final value = await api!.getJson('/v1/me/notifications');
        if (value is! List) {
          throw const FormatException(
            'The API returned invalid notifications.',
          );
        }
        return value
            .map((item) => AppNotification.fromJson(_object(item)))
            .toList();
      });
    }
    final uid = auth.currentUser?.uid;
    if (uid == null) return const Stream.empty();
    return firestore
        .collection('notifications')
        .where('recipientId', isEqualTo: uid)
        .snapshots()
        .map((snapshot) {
          final notifications = snapshot.docs
              .map(AppNotification.fromSnapshot)
              .toList();
          notifications.sort(
            (a, b) => (b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0))
                .compareTo(
                  a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0),
                ),
          );
          return notifications;
        });
  }

  @override
  Future<void> markAsRead(String notificationId) async {
    if (usePostgresBackend) {
      await api!.patchJson('/v1/me/notifications/$notificationId', {
        'read': true,
      });
      return;
    }
    final uid = auth.currentUser?.uid;
    if (uid == null) throw StateError('Sign in to update notifications.');
    await firestore.collection('notifications').doc(notificationId).update({
      'read': true,
    });
  }

  @override
  Future<void> markAllAsRead() async {
    if (usePostgresBackend) {
      await api!.postJson('/v1/me/notifications/read-all');
      return;
    }
    final uid = auth.currentUser?.uid;
    if (uid == null) throw StateError('Sign in to update notifications.');
    final snapshot = await firestore
        .collection('notifications')
        .where('recipientId', isEqualTo: uid)
        .where('read', isEqualTo: false)
        .get();
    if (snapshot.docs.isEmpty) return;
    final batch = firestore.batch();
    for (final document in snapshot.docs) {
      batch.update(document.reference, {'read': true});
    }
    await batch.commit();
  }
}

Map<String, dynamic> _object(Object? value) {
  if (value is Map<String, dynamic>) return value;
  throw const FormatException('The API returned invalid notification data.');
}
