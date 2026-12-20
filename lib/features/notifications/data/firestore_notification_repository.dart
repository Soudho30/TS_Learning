import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../domain/app_notification.dart';
import '../domain/notification_repository.dart';

class FirestoreNotificationRepository implements NotificationRepository {
  FirestoreNotificationRepository({
    required this.firestore,
    required this.auth,
  });

  final FirebaseFirestore firestore;
  final FirebaseAuth auth;

  @override
  Stream<List<AppNotification>> watchForCurrentUser() {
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
            (a, b) =>
                (b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0))
                    .compareTo(a.createdAt ??
                        DateTime.fromMillisecondsSinceEpoch(0)),
          );
          return notifications;
        });
  }

  @override
  Future<void> markAsRead(String notificationId) async {
    final uid = auth.currentUser?.uid;
    if (uid == null) throw StateError('Sign in to update notifications.');
    await firestore.collection('notifications').doc(notificationId).update({
      'read': true,
    });
  }

  @override
  Future<void> markAllAsRead() async {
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
