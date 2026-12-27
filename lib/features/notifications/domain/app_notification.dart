import 'package:cloud_firestore/cloud_firestore.dart';

class AppNotification {
  const AppNotification({
    required this.id,
    required this.recipientId,
    required this.title,
    required this.body,
    required this.read,
    required this.createdAt,
  });

  final String id;
  final String recipientId;
  final String title;
  final String body;
  final bool read;
  final DateTime? createdAt;

  factory AppNotification.fromSnapshot(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data();
    final createdAt = data?['createdAt'];
    if (data == null ||
        data['recipientId'] is! String ||
        data['title'] is! String ||
        data['body'] is! String ||
        data['read'] is! bool ||
        (createdAt != null && createdAt is! Timestamp)) {
      throw const FormatException('The notification data is invalid.');
    }

    return AppNotification(
      id: snapshot.id,
      recipientId: data['recipientId'] as String,
      title: data['title'] as String,
      body: data['body'] as String,
      read: data['read'] as bool,
      createdAt: (createdAt as Timestamp?)?.toDate(),
    );
  }

  factory AppNotification.fromJson(Map<String, dynamic> data) {
    final id = data['id'];
    final recipientId = data['recipientId'];
    final title = data['title'];
    final body = data['body'];
    final read = data['read'];
    if (id is! String ||
        recipientId is! String ||
        title is! String ||
        body is! String ||
        read is! bool) {
      throw const FormatException('The notification data is invalid.');
    }
    return AppNotification(
      id: id,
      recipientId: recipientId,
      title: title,
      body: body,
      read: read,
      createdAt: _dateTimeOrNull(data['createdAt']),
    );
  }
}

DateTime? _dateTimeOrNull(Object? value) {
  if (value is Timestamp) return value.toDate();
  if (value is String) return DateTime.tryParse(value);
  return null;
}
