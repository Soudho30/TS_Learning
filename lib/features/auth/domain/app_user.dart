import 'package:cloud_firestore/cloud_firestore.dart';

enum UserRole {
  student,
  teacher,
  admin;

  static UserRole fromValue(Object? value) {
    return switch (value) {
      'student' => UserRole.student,
      'teacher' => UserRole.teacher,
      'admin' => UserRole.admin,
      _ => throw FormatException('Unsupported user role: $value'),
    };
  }
}

class AppUser {
  const AppUser({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
    required this.photoUrl,
    required this.createdAt,
  });

  final String uid;
  final String name;
  final String email;
  final UserRole role;
  final String? photoUrl;
  final DateTime createdAt;

  factory AppUser.fromSnapshot(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data();
    if (data == null) {
      throw const FormatException('The user profile is missing.');
    }

    final uid = data['uid'];
    final name = data['name'];
    final email = data['email'];
    final photoUrl = data['photoURL'];
    final createdAt = data['createdAt'];

    if (uid is! String || name is! String || email is! String) {
      throw const FormatException('The user profile is invalid.');
    }
    if (photoUrl != null && photoUrl is! String) {
      throw const FormatException('The profile photo URL is invalid.');
    }
    if (createdAt is! Timestamp) {
      throw const FormatException('The profile creation date is invalid.');
    }

    return AppUser(
      uid: uid,
      name: name,
      email: email,
      role: UserRole.fromValue(data['role']),
      photoUrl: photoUrl,
      createdAt: createdAt.toDate(),
    );
  }

  factory AppUser.fromJson(Map<String, dynamic> data) {
    final uid = data['uid'];
    final name = data['name'];
    final email = data['email'];
    final photoUrl = data['photoUrl'];
    final createdAt = _parseDate(data['createdAt']);
    if (uid is! String || name is! String || email is! String) {
      throw const FormatException('The user profile is invalid.');
    }
    if (photoUrl != null && photoUrl is! String) {
      throw const FormatException('The profile photo URL is invalid.');
    }
    if (createdAt == null) {
      throw const FormatException('The profile creation date is invalid.');
    }
    return AppUser(
      uid: uid,
      name: name,
      email: email,
      role: UserRole.fromValue(data['role']),
      photoUrl: photoUrl,
      createdAt: createdAt,
    );
  }
}

DateTime? _parseDate(Object? value) {
  if (value is Timestamp) return value.toDate();
  if (value is String) return DateTime.tryParse(value);
  return null;
}
