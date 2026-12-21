import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../application/notifications_controller.dart';

/// Bell button with an unread count badge that opens the activity center.
class NotificationBell extends ConsumerWidget {
  const NotificationBell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unread = ref.watch(unreadNotificationCountProvider);
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    return IconButton(
      tooltip: unread > 0 ? 'Activity, $unread unread' : 'Activity',
      onPressed: () => context.push(AppRoutes.activity),
      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      icon: Stack(
        clipBehavior: Clip.none,
        children: [
          Icon(Icons.notifications_none, color: colors.ink),
          if (unread > 0)
            Positioned(
              right: -4,
              top: -4,
              child: Container(
                constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                padding: const EdgeInsets.symmetric(horizontal: 4),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: colors.rust,
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: colors.paper, width: 1),
                ),
                child: Text(
                  unread > 9 ? '9+' : '$unread',
                  style: TextStyle(
                    color: colors.paperRaised,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    height: 1.1,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
