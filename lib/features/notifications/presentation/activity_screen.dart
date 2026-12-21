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

  @override
  Widget build(BuildContext context) {
    final notes = ref.watch(notificationsProvider);
    final unread = ref.watch(unreadNotificationCountProvider);
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;

    return PaperScaffold(
      appBar: AppBar(
        title: const Text('Activity'),
        actions: [
          if (unread > 0)
            Padding(
              padding: const EdgeInsets.only(right: AppTokens.space8),
              child: TextButton(
                onPressed: _markingAll ? null : _markAll,
                style: TextButton.styleFrom(
                  foregroundColor: colors.ink,
                  minimumSize: const Size(48, 48),
                ),
                child: Text(_markingAll ? 'Marking\u2026' : 'Mark all read'),
              ),
            ),
        ],
      ),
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
              onRefresh: () async => ref.invalidate(notificationsProvider),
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
          final grouped = <String, List<AppNotification>>{};
          for (final note in list) {
            final local = note.createdAt.toLocal();
            final day = DateTime(local.year, local.month, local.day);
            final key = day == today
                ? 'Today'
                : (day == today.subtract(const Duration(days: 1))
                    ? 'Yesterday'
                    : 'Earlier');
            grouped.putIfAbsent(key, () => []).add(note);
          }
          final sections = ['Today', 'Yesterday', 'Earlier']
              .where((key) => grouped.containsKey(key))
              .toList();
          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(notificationsProvider),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(bottom: AppTokens.space24),
              children: [
                for (final section in sections) ...[
                  const SizedBox(height: AppTokens.space8),
                  Text(
                    section.toUpperCase(),
                    style: AppTypography.label.copyWith(
                      color: colors.inkMuted,
                    ),
                  ),
                  const SizedBox(height: AppTokens.space8),
                  for (final note in grouped[section]!)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppTokens.space8),
                      child: _NotificationTile(
                        note: note,
                        icon: _iconFor(note.kind),
                        onTap: () => _open(note),
                      ),
                    ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({
    required this.note,
    required this.icon,
    required this.onTap,
  });

  final AppNotification note;
  final IconData icon;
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
      child: Material(
        color: unread ? colors.ochreSoft : colors.paperRaised,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          side: BorderSide(color: unread ? colors.ochre : colors.rule),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.all(AppTokens.space12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icon, size: 22, color: colors.ochreInk),
                  const SizedBox(width: AppTokens.space12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          note.title,
                          style: AppTypography.bodyStrong
                              .copyWith(color: colors.ink),
                        ),
                        const SizedBox(height: AppTokens.space4),
                        Text(
                          note.body,
                          style: AppTypography.body
                              .copyWith(color: colors.inkSoft),
                        ),
                        const SizedBox(height: AppTokens.space4),
                        Text(
                          Dates.formatDateTime(note.createdAt),
                          style: AppTypography.caption
                              .copyWith(color: colors.inkMuted),
                        ),
                      ],
                    ),
                  ),
                  if (unread) ...[
                    const SizedBox(width: AppTokens.space8),
                    Semantics(
                      label: 'Unread',
                      child: Container(
                        width: 10,
                        height: 10,
                        margin: const EdgeInsets.only(top: AppTokens.space4),
                        decoration: BoxDecoration(
                          color: colors.rust,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
