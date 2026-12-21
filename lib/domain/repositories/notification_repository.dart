import '../models/app_notification.dart';

abstract interface class NotificationRepository {
  Future<List<AppNotification>> fetchMyNotifications();
  Stream<List<AppNotification>> watchMyNotifications();
  Future<void> markRead(int notificationId);
  Future<void> markAllRead();
}
