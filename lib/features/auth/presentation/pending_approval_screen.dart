import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/enums.dart';
import 'auth_widgets.dart';

/// Pending gate for Kabariwala accounts. Email verification and admin
/// approval are shown as two separate steps; approval is detected through
/// Realtime, on app resume, on pull-to-refresh and via the Refresh button.
class PendingApprovalScreen extends ConsumerStatefulWidget {
  const PendingApprovalScreen({super.key});

  @override
  ConsumerState<PendingApprovalScreen> createState() =>
      _PendingApprovalScreenState();
}

class _PendingApprovalScreenState extends ConsumerState<PendingApprovalScreen>
    with WidgetsBindingObserver {
  bool _refreshing = false;
  DateTime? _lastChecked;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    if (_refreshing) return;
    setState(() => _refreshing = true);
    await ref.read(authControllerProvider.notifier).refresh();
    if (!mounted) return;
    setState(() {
      _refreshing = false;
      _lastChecked = DateTime.now();
    });
  }

  @override
  Widget build(BuildContext context) {
    // Realtime updates arrive through the owner-scoped profile stream. When
    // the status leaves pending, refresh the controller so the router moves
    // an approved collector into the app (or a rejected one to suspended).
    ref.listen(myProfileStreamProvider, (_, next) {
      final profile = next.valueOrNull;
      if (profile != null && profile.accountStatus != AccountStatus.pending) {
        ref.read(authControllerProvider.notifier).refresh();
      }
    });

    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    final profile = ref.watch(currentProfileProvider).valueOrNull;
    final email =
        ref.watch(authRepositoryProvider).currentEmail ?? 'your email';
    final firstName = profile?.fullName.trim().split(RegExp(r'\s+')).first;
    final statusReason = profile?.statusReason;

    return PaperScaffold(
      padding: EdgeInsets.zero,
      child: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppTokens.space16),
          children: [
            const SizedBox(height: AppTokens.space16),
            Container(
              width: 56,
              height: 56,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: colors.ochreSoft,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.hourglass_top, color: colors.ochreInk),
            ),
            const SizedBox(height: AppTokens.space16),
            Text(
              firstName == null || firstName.isEmpty
                  ? 'Almost there.'
                  : 'Almost there, $firstName.',
              style: AppTypography.h1.copyWith(color: colors.ink),
            ),
            const SizedBox(height: AppTokens.space8),
            Text(
              'Your Kabariwala account needs a quick review before you can accept pickups.',
              style: AppTypography.body.copyWith(color: colors.inkSoft),
            ),
            const SizedBox(height: AppTokens.space24),
            const VerifiedBanner(
              title: 'Email verified',
              message:
                  'Your email is confirmed. Signing in on another device will work.',
            ),
            const SizedBox(height: AppTokens.space16),
            Container(
              padding: const EdgeInsets.all(AppTokens.space16),
              decoration: BoxDecoration(
                color: colors.paperRaised,
                borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                border: Border.all(color: colors.rule),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'REVIEW STATUS',
                    style: AppTypography.label.copyWith(color: colors.ochreInk),
                  ),
                  const SizedBox(height: AppTokens.space12),
                  const _ReviewStep(
                    icon: Icons.check_circle,
                    active: true,
                    title: 'Email verified',
                    detail: 'Confirmed with your 6-digit code or email link.',
                  ),
                  const _ReviewStep(
                    icon: Icons.pending_actions,
                    active: false,
                    title: 'Kabariwala approval',
                    detail:
                        'An admin checks your name and area before activating the account.',
                  ),
                  if (statusReason != null && statusReason.trim().isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: AppTokens.space8),
                      child: Text(
                        'Note: $statusReason',
                        style: AppTypography.caption
                            .copyWith(color: colors.inkSoft),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppTokens.space12),
            const InfoNote(
              text:
                  'This screen updates automatically when an admin approves you. You can also pull down, tap Refresh status, or reopen the app.',
            ),
            const SizedBox(height: AppTokens.space16),
            LedgerRow(label: 'Signed in as', value: email),
            if (_lastChecked != null)
              Padding(
                padding: const EdgeInsets.only(top: AppTokens.space8),
                child: Text(
                  'Last checked ${TimeOfDay.fromDateTime(_lastChecked!).format(context)}',
                  style: AppTypography.caption.copyWith(color: colors.inkMuted),
                ),
              ),
            const SizedBox(height: AppTokens.space24),
            PrimaryButton(
              label: 'Refresh status',
              icon: Icons.refresh,
              loading: _refreshing,
              onPressed: _refreshing ? null : _refresh,
            ),
            const SizedBox(height: AppTokens.space12),
            SecondaryButton(
              label: 'Sign out',
              icon: Icons.logout,
              danger: true,
              onPressed: () =>
                  ref.read(authControllerProvider.notifier).signOut(),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReviewStep extends StatelessWidget {
  const _ReviewStep({
    required this.icon,
    required this.active,
    required this.title,
    required this.detail,
  });

  final IconData icon;
  final bool active;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    final color = active ? colors.moss : colors.ochreInk;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppTokens.space12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: AppTokens.space8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTypography.bodyStrong.copyWith(color: colors.ink),
                ),
                Text(
                  detail,
                  style: AppTypography.caption.copyWith(color: colors.inkSoft),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
