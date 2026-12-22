import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/providers.dart';
import '../../../core/error/app_failure.dart';
import '../../../core/formatting/dates.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/enums.dart';
import '../../../domain/models/app_notification.dart';
import '../application/notifications_controller.dart';

/// Activity / notification center. Reads the owner-scoped `notifications`
/// feed, updates live through Realtime and lets users jump to the related
/// pickup.
class ActivityScreen extends ConsumerStatefulWidget {
  const ActivityScreen({super.key});

  @override
  ConsumerState<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends ConsumerState<ActivityScreen> {
  bool _markingAll = false;

  Future<void> _markAll() async {
    setState(() => _markingAll = true);
    try {
      await ref.read(notificationActionsProvider).markAllRead();
    } on AppFailure catch (failure) {
      if (mounted) showAppSnack(context, failure.message, isError: true);
    } catch (_) {
      if (mounted) {
        showAppSnack(context, 'Could not mark notifications as read.',
            isError: true);
      }
    } finally {
      if (mounted) setState(() => _markingAll = false);
    }
  }

  Future<void> _open(AppNotification note) async {
    if (!note.isRead) {
      try {
        await ref.read(notificationActionsProvider).markRead(note.id);
      } catch (_) {
        // Opening the screen is still useful if marking read failed.
      }
    }
    if (!mounted) return;
    var profile = ref.read(currentProfileProvider).valueOrNull;
    if (profile == null) {
      // The profile may still be loading when a notification is tapped.
      try {
        profile = await ref.read(authControllerProvider.future);
      } catch (_) {
        profile = ref.read(currentProfileProvider).valueOrNull;
      }
    }
    if (!mounted) return;
    final role = profile?.role;
    final bookingId = note.bookingId;
    if (bookingId == null) return;
    if (role == UserRole.collector) {
      context.go(AppRoutes.collectorActive);
      return;
    }
    if (!mounted) return;
    if (note.kind == 'booking_completed') {
      context.push(AppRoutes.receipt(bookingId));
    } else {
      context.push(AppRoutes.pickupDetail(bookingId));
    }
  }

  IconData _iconFor(String kind) => switch (kind) {
        'booking_requested' => Icons.receipt_long_outlined,
        'booking_accepted' => Icons.handshake_outlined,
        'booking_started' => Icons.local_shipping_outlined,
        'booking_weighed' => Icons.scale_outlined,
        'booking_completed' => Icons.task_alt,
        'booking_cancelled' => Icons.cancel_outlined,
        'account_approved' ||
        'account_reactivated' =>
          Icons.verified_user_outlined,
        'account_rejected' || 'account_suspended' => Icons.block_outlined,
        'support_update' => Icons.support_agent_outlined,
        _ => Icons.notifications_none,
      };

  String _dayLabel(DateTime day, DateTime today) {
    if (day == today) return 'Today';
    if (day == today.subtract(const Duration(days: 1))) return 'Yesterday';
    return Dates.formatDate(day);
  }

  @override
  Widget build(BuildContext context) {
    final notes = ref.watch(notificationsProvider);
    final unread = ref.watch(unreadNotificationCountProvider);
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;

    return PaperScaffold(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(
            kicker: 'ACTIVITY',
            title: 'Activity',
            action: unread > 0
                ? TextButton(
                    onPressed: _markingAll ? null : _markAll,
                    style: TextButton.styleFrom(
                      foregroundColor: colors.moss,
                      minimumSize: const Size(48, 48),
                    ),
                    child:
                        Text(_markingAll ? 'Marking\u2026' : 'Mark all read'),
                  )
                : null,
            bottomGap: AppTokens.space16,
          ),
          Expanded(
            child: notes.when(
              loading: () => ListView(
                children: const [
                  SkeletonCard(lines: 3),
                  SizedBox(height: AppTokens.space12),
                  SkeletonCard(lines: 2),
                  SizedBox(height: AppTokens.space12),
                  SkeletonCard(lines: 3),
                ],
              ),
              error: (error, _) => ErrorState(
                failure: error is AppFailure
                    ? error
                    : const AppFailure(
                        code: 'NOTIFICATIONS',
                        message: 'We could not load your activity.',
                        isRetryable: true,
                      ),
                onRetry: () => ref.invalidate(notificationsProvider),
              ),
              data: (list) {
                if (list.isEmpty) {
                  return RefreshIndicator(
                    onRefresh: () async =>
                        ref.invalidate(notificationsProvider),
                    child: LayoutBuilder(
                      builder: (context, constraints) => ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: [
                          SizedBox(
                            height: constraints.maxHeight,
                            child: const EmptyState(
                              icon: Icons.notifications_none,
                              title: 'No activity yet',
                              message:
                                  'Pickup updates and account messages will appear here.',
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }
                final now = DateTime.now();
                final today = DateTime(now.year, now.month, now.day);
                final grouped = <DateTime, List<AppNotification>>{};
                for (final note in list) {
                  final local = note.createdAt.toLocal();
                  final day = DateTime(local.year, local.month, local.day);
                  grouped.putIfAbsent(day, () => []).add(note);
                }
                final days = grouped.keys.toList()
                  ..sort((a, b) => b.compareTo(a));
                return RefreshIndicator(
                  onRefresh: () async => ref.invalidate(notificationsProvider),
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.only(bottom: AppTokens.space24),
                    children: [
                      for (final day in days) ...[
                        Padding(
                          padding: const EdgeInsets.only(
                            top: AppTokens.space8,
                            bottom: AppTokens.space8,
                          ),
                          child: Text(
                            _dayLabel(day, today).toUpperCase(),
                            style: AppTypography.label
                                .copyWith(color: colors.moss),
                          ),
                        ),
                        for (final note in grouped[day]!)
                          Padding(
                            padding: const EdgeInsets.only(
                              bottom: AppTokens.space8,
                            ),
                            child: _NotificationTile(
                              note: note,
                              icon: _iconFor(note.kind),
                              now: now,
                              onTap: () => _open(note),
                            ),
                          ),
                      ],
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Short relative label for the right side of a notification card.
String relativeNotificationTime(DateTime when, DateTime now) {
  final local = when.toLocal();
  final diff = now.difference(local);
  if (diff.isNegative || diff.inSeconds < 60) return 'Just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  if (diff.inDays < 7) return '${diff.inDays}d ago';
  return Dates.formatDate(local);
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({
    required this.note,
    required this.icon,
    required this.now,
    required this.onTap,
  });

  final AppNotification note;
  final IconData icon;
  final DateTime now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    final unread = !note.isRead;
    return Semantics(
      button: note.bookingId != null,
      label: '${unread ? 'Unread. ' : ''}${note.title}. ${note.body}',
      excludeSemantics: true,
      child: AppCard(
        onTap: onTap,
        padding: const EdgeInsets.all(AppTokens.space12),
        color: unread ? colors.ochreSoft : null,
        borderColor: unread ? colors.ochre : null,
        radius: AppTokens.radiusMd,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: unread ? colors.paperRaised : colors.mossSoft,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 18, color: colors.ochreInk),
            ),
            const SizedBox(width: AppTokens.space12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    note.title,
                    style: AppTypography.bodyStrong.copyWith(color: colors.ink),
                  ),
                  const SizedBox(height: AppTokens.space4),
                  Text(
                    note.body,
                    style: AppTypography.body.copyWith(color: colors.inkSoft),
                  ),
                  const SizedBox(height: AppTokens.space4),
                  Text(
                    Dates.formatDateTime(note.createdAt),
                    style:
                        AppTypography.caption.copyWith(color: colors.inkMuted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppTokens.space8),
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (unread)
                  Semantics(
                    label: 'Unread',
                    child: Container(
                      width: 10,
                      height: 10,
                      margin: const EdgeInsets.only(bottom: AppTokens.space4),
                      decoration: BoxDecoration(
                        color: colors.rust,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                Text(
                  relativeNotificationTime(note.createdAt, now),
                  style: AppTypography.caption.copyWith(color: colors.inkMuted),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
