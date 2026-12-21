import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../domain/models/app_notification.dart';

/// Live notification feed from the in-app notifications table. Realtime
/// updates arrive through the repository stream; reconnecting also refreshes.
final notificationsProvider =
    StreamProvider.autoDispose<List<AppNotification>>((ref) {
  ref.watch(reconnectSignalProvider);
  return ref.watch(notificationRepositoryProvider).watchMyNotifications();
});

final unreadNotificationCountProvider = Provider.autoDispose<int>((ref) {
  final notes = ref.watch(notificationsProvider).valueOrNull ?? const [];
  return notes.where((note) => !note.isRead).length;
});

final notificationActionsProvider =
    Provider.autoDispose<NotificationActions>(NotificationActions.new);

class NotificationActions {
  NotificationActions(this._ref);
  final Ref _ref;

  Future<void> markRead(int id) async {
    await _ref.read(notificationRepositoryProvider).markRead(id);
    _ref.invalidate(notificationsProvider);
  }

  Future<void> markAllRead() async {
    await _ref.read(notificationRepositoryProvider).markAllRead();
    _ref.invalidate(notificationsProvider);
  }
}
