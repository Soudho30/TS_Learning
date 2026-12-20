import 'app_notification.dart';

abstract interface class NotificationRepository {
  Stream<List<AppNotification>> watchForCurrentUser();

  Future<void> markAsRead(String notificationId);

  Future<void> markAllAsRead();
}
