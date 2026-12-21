import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/models/app_notification.dart';
import '../../domain/repositories/notification_repository.dart';
import 'error_mapper.dart';
import 'supabase_mappers.dart';

class SupabaseNotificationRepository implements NotificationRepository {
  SupabaseNotificationRepository(this._client);
  final SupabaseClient _client;

  String get _uid => _client.auth.currentUser!.id;

  @override
  Future<List<AppNotification>> fetchMyNotifications() async {
    try {
      final rows = asMaps(await _client
          .from('notifications')
          .select('id, kind, title, body, booking_id, read_at, created_at')
          .eq('user_id', _uid)
          .order('created_at', ascending: false)
          .limit(100));
      return rows.map(AppNotification.fromMap).toList();
    } catch (e) {
      throw mapError(e);
    }
  }

  @override
  Stream<List<AppNotification>> watchMyNotifications() {
    return _client
        .from('notifications')
        .stream(primaryKey: ['id'])
        .eq('user_id', _uid)
        .limit(100)
        .map((rows) {
          final list = rows.map(AppNotification.fromMap).toList();
          list.sort((a, b) {
            final byTime = b.createdAt.compareTo(a.createdAt);
            return byTime != 0 ? byTime : b.id.compareTo(a.id);
          });
          return list;
        });
  }

  @override
  Future<void> markRead(int notificationId) async {
    try {
      await _client.rpc('mark_notification_read',
          params: {'p_notification_id': notificationId});
    } catch (e) {
      throw mapError(e);
    }
  }

  @override
  Future<void> markAllRead() async {
    try {
      await _client.rpc('mark_all_notifications_read');
    } catch (e) {
      throw mapError(e);
    }
  }
}
