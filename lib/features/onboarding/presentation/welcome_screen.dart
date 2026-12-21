import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/providers.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/enums.dart';

/// First-run chooser: explains the two sides of SmartKabari and links to
/// role-aware sign-up or the walkthrough.
class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key});

  Future<void> _start(
    BuildContext context,
    WidgetRef ref,
    UserRole role,
    String destination,
  ) async {
    await ref.read(settingsControllerProvider.notifier).markWelcomeSeen();
    if (!context.mounted) return;
    if (destination == 'signup') {
      context.go('${AppRoutes.signup}?role=${role.name}');
    } else if (destination == 'login') {
      context.go(AppRoutes.login);
    } else {
      context.go(AppRoutes.walkthroughFor(role));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    return PaperScaffold(
      child: ListView(
        padding: const EdgeInsets.symmetric(vertical: AppTokens.space24),
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: colors.moss,
                  borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                  border: Border.all(color: colors.ink),
                ),
                child: Icon(
                  Icons.recycling,
                  color: colors.isDark ? colors.paper : colors.paperRaised,
                ),
              ),
              const SizedBox(width: AppTokens.space12),
              Text(
                'SmartKabari',
                style: AppTypography.h1.copyWith(color: colors.ink),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space12),
          Text(
            'Scrap pickup, weighed honestly.',
            style: AppTypography.body.copyWith(color: colors.inkSoft),
          ),
          const SizedBox(height: AppTokens.space24),
          WeighSlipCard(
            slipNo: 'WELCOME',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Sell your scrap at today\u2019s rates, without the guesswork.',
                  style: AppTypography.title.copyWith(color: colors.ink),
                ),
                const SizedBox(height: AppTokens.space8),
                Text(
                  'See per-kg rates, book a pickup in a two-hour window, and '
                  'watch every material get weighed on a digital slip before '
                  'you are paid in cash.',
                  style: AppTypography.body.copyWith(color: colors.inkSoft),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppTokens.space24),
          _RoleCard(
            icon: Icons.home_work_outlined,
            kicker: 'FOR HOUSEHOLDS & SHOPS',
            title: 'I have scrap to sell',
            body:
                'Estimate value, book a pickup, confirm weights and keep receipts.',
            primaryLabel: 'Continue as customer',
            onPrimary: () => _start(context, ref, UserRole.customer, 'signup'),
            secondaryLabel: 'How it works',
            onSecondary: () =>
                _start(context, ref, UserRole.customer, 'walkthrough'),
          ),
          const SizedBox(height: AppTokens.space16),
          _RoleCard(
            icon: Icons.local_shipping_outlined,
            kicker: 'FOR KABARIWALAS',
            title: 'I collect scrap',
            body:
                'Find open pickups near you, accept jobs, record weights and track earnings.',
            primaryLabel: 'Continue as kabariwala',
            onPrimary: () => _start(context, ref, UserRole.collector, 'signup'),
            secondaryLabel: 'How it works',
            onSecondary: () =>
                _start(context, ref, UserRole.collector, 'walkthrough'),
          ),
          const SizedBox(height: AppTokens.space24),
          SecondaryButton(
            label: 'I already have an account',
            icon: Icons.login,
            onPressed: () => _start(context, ref, UserRole.customer, 'login'),
          ),
          const SizedBox(height: AppTokens.space8),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: AppTokens.space8,
            children: [
              TextButton(
                onPressed: () => context.push(AppRoutes.help),
                child: const Text('Help & FAQ'),
              ),
              TextButton(
                onPressed: () => context.push(AppRoutes.privacy),
                child: const Text('Privacy'),
              ),
              TextButton(
                onPressed: () => context.push(AppRoutes.terms),
                child: const Text('Terms'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({
    required this.icon,
    required this.kicker,
    required this.title,
    required this.body,
    required this.primaryLabel,
    required this.onPrimary,
    required this.secondaryLabel,
    required this.onSecondary,
  });

  final IconData icon;
  final String kicker;
  final String title;
  final String body;
  final String primaryLabel;
  final VoidCallback onPrimary;
  final String secondaryLabel;
  final VoidCallback onSecondary;

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    return Container(
      padding: const EdgeInsets.all(AppTokens.space16),
      decoration: BoxDecoration(
        color: colors.paperRaised,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        border: Border.all(color: colors.rule),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: colors.ochreInk, size: 28),
              const SizedBox(width: AppTokens.space12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      kicker,
                      style:
                          AppTypography.label.copyWith(color: colors.ochreInk),
                    ),
                    Text(
                      title,
                      style: AppTypography.title.copyWith(color: colors.ink),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space8),
          Text(
            body,
            style: AppTypography.body.copyWith(color: colors.inkSoft),
          ),
          const SizedBox(height: AppTokens.space16),
          PrimaryButton(label: primaryLabel, onPressed: onPrimary),
          const SizedBox(height: AppTokens.space4),
          Align(
            alignment: Alignment.center,
            child: TextButton(
              onPressed: onSecondary,
              style: TextButton.styleFrom(
                foregroundColor: colors.ink,
                minimumSize: const Size(48, 48),
              ),
              child: Text(secondaryLabel),
            ),
          ),
        ],
      ),
    );
  }
}
