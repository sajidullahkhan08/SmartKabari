import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/widgets.dart';

class SuspendedScreen extends ConsumerWidget {
  const SuspendedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    final profile = ref.watch(currentProfileProvider).valueOrNull;
    final email = ref.watch(authRepositoryProvider).currentEmail;
    final reason = profile?.statusReason?.trim();
    return PaperScaffold(
      child: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const EmptyState(
                icon: Icons.block,
                title: 'Your account is suspended.',
                message:
                    'Contact the SmartKabari team if you think this is a mistake.',
              ),
              if (reason != null && reason.isNotEmpty) ...[
                const SizedBox(height: AppTokens.space12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppTokens.space12),
                  decoration: BoxDecoration(
                    color: colors.rustSoft,
                    borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                    border:
                        Border(left: BorderSide(color: colors.rust, width: 2)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'REASON',
                        style: AppTypography.label.copyWith(color: colors.rust),
                      ),
                      const SizedBox(height: AppTokens.space4),
                      Text(
                        reason,
                        style: AppTypography.body.copyWith(color: colors.ink),
                      ),
                    ],
                  ),
                ),
              ],
              if (email != null) ...[
                const SizedBox(height: AppTokens.space12),
                Text(
                  email,
                  style: AppTypography.caption.copyWith(color: colors.inkSoft),
                ),
              ],
              const SizedBox(height: AppTokens.space24),
              SecondaryButton(
                label: 'Sign out',
                onPressed: () =>
                    ref.read(authControllerProvider.notifier).signOut(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
