import 'package:cloud_firestore/cloud_firestore.dart';

class LiveStream {
  const LiveStream({
    required this.id,
    required this.teacherId,
    required this.title,
    required this.youtubeUrl,
    required this.isLive,
  });

  final String id;
  final String teacherId;
  final String title;
  final String youtubeUrl;
  final bool isLive;

  factory LiveStream.fromSnapshot(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data();
    if (data == null ||
        data['teacherId'] is! String ||
        data['title'] is! String ||
        data['youtubeUrl'] is! String ||
        data['isLive'] is! bool) {
      throw const FormatException('The live stream data is invalid.');
    }
    return LiveStream(
      id: snapshot.id,
      teacherId: data['teacherId'] as String,
      title: data['title'] as String,
      youtubeUrl: data['youtubeUrl'] as String,
      isLive: data['isLive'] as bool,
    );
  }

  factory LiveStream.fromJson(Map<String, dynamic> data) {
    final id = data['id'];
    final teacherId = data['teacherId'];
    final title = data['title'];
    final youtubeUrl = data['youtubeUrl'];
    final isLive = data['isLive'];
    if (id is! String ||
        teacherId is! String ||
        title is! String ||
        youtubeUrl is! String ||
        isLive is! bool) {
      throw const FormatException('The live stream data is invalid.');
    }
    return LiveStream(
      id: id,
      teacherId: teacherId,
      title: title,
      youtubeUrl: youtubeUrl,
      isLive: isLive,
    );
  }
}
