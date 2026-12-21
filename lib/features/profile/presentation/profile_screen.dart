import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/providers.dart';
import '../../../core/error/app_failure.dart';
import '../../../core/formatting/dates.dart';
import '../../../core/formatting/money.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/enums.dart';
import '../../../domain/models/app_settings.dart';
import '../../../domain/models/booking.dart';
import '../../../domain/models/collector_earnings.dart';
import '../../../domain/models/profile.dart';
import '../../admin/presentation/admin_entry_button.dart';
import '../../notifications/application/notifications_controller.dart';
import '../application/profile_edit_controller.dart';

/// Collector summary: completed jobs from their booking list and total
/// earnings from the server ledger.
final collectorProfileStatsProvider =
    FutureProvider.autoDispose<({int completedJobs, int totalPaisa})>(
        (ref) async {
  final repo = ref.watch(collectorRepositoryProvider);
  final results = await Future.wait<Object>([
    repo.fetchMyCollectorJobs(),
    repo.fetchMyEarnings(),
  ]);
  final jobs = results[0] as List<Booking>;
  final earnings = results[1] as CollectorEarnings;
  final completed =
      jobs.where((job) => job.status == BookingStatus.completed).length;
  return (completedJobs: completed, totalPaisa: earnings.totalPaisa);
});

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  Future<void> _save(Profile profile) async {
    final saved =
        await ref.read(profileEditControllerProvider(profile).notifier).save();
    if (!mounted) return;
    if (saved) showAppSnack(context, 'Profile updated.');
  }

  Future<void> _signOut() async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Sign out?',
      message: 'You will need to sign in again to request or track pickups.',
      confirmLabel: 'Sign out',
      danger: true,
    );
    if (!confirmed || !mounted) return;
    try {
      await ref.read(authControllerProvider.notifier).signOut();
    } catch (error) {
      if (!mounted) return;
      showAppSnack(
        context,
        error is AppFailure
            ? error.message
            : 'Could not sign out. Please try again.',
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(currentProfileProvider);

    return PaperScaffold(
      child: profile.when(
        loading: () => ListView(
          padding: const EdgeInsets.only(top: AppTokens.space24),
          children: const [
            Center(child: LoadingBlock(lines: 6)),
          ],
        ),
        error: (error, _) => ErrorState(
          failure: error is AppFailure
              ? error
              : const AppFailure(
                  code: 'PROFILE',
                  message: 'We could not load your profile.',
                  isRetryable: true,
                ),
          onRetry: () => ref.read(authControllerProvider.notifier).refresh(),
        ),
        data: (profile) {
          if (profile == null) {
            return const EmptyState(
              icon: Icons.person_outline,
              title: 'Please sign in',
              message: 'Your profile appears after signing in.',
            );
          }
          return _ProfileForm(
            profile: profile,
            onSave: () => _save(profile),
            onSignOut: _signOut,
          );
        },
      ),
    );
  }
}

class _ProfileForm extends ConsumerStatefulWidget {
  const _ProfileForm({
    required this.profile,
    required this.onSave,
    required this.onSignOut,
  });

  final Profile profile;
  final VoidCallback onSave;
  final VoidCallback onSignOut;

  @override
  ConsumerState<_ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends ConsumerState<_ProfileForm> {
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  final _cityController = TextEditingController(text: ProfileEditState.city);

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.profile.fullName);
    _phoneController = TextEditingController(text: widget.profile.phone);
  }

  @override
  void didUpdateWidget(covariant _ProfileForm oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.profile.fullName != widget.profile.fullName) {
      _nameController.text = widget.profile.fullName;
    }
    if (oldWidget.profile.phone != widget.profile.phone) {
      _phoneController.text = widget.profile.phone;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _cityController.dispose();
    super.dispose();
  }

  String get _initials {
    final parts = widget.profile.fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    final first = parts.first.substring(0, 1);
    final last = parts.length > 1 ? parts.last.substring(0, 1) : '';
    return '$first$last'.toUpperCase();
  }

  String get _roleLabel =>
      widget.profile.role == UserRole.customer ? 'CUSTOMER' : 'KABARIWALA';

  String get _statusLabel => switch (widget.profile.accountStatus) {
        AccountStatus.active => 'Active',
        AccountStatus.pending => 'Pending verification',
        AccountStatus.suspended => 'Suspended',
      };

  bool get _isCollector => widget.profile.role == UserRole.collector;

  @override
  Widget build(BuildContext context) {
    final provider = profileEditControllerProvider(widget.profile);
    final state = ref.watch(provider);
    final controller = ref.read(provider.notifier);
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    final stacked = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    final settings = ref.watch(settingsControllerProvider);
    final settingsController = ref.read(settingsControllerProvider.notifier);
    final unread = ref.watch(unreadNotificationCountProvider);

    return ListView(
      padding: const EdgeInsets.only(bottom: AppTokens.space24),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 64,
              height: 64,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: colors.moss,
                shape: BoxShape.circle,
              ),
              child: Text(
                _initials,
                semanticsLabel: 'Initials $_initials',
                style: AppTypography.h2.copyWith(
                  color: colors.isDark ? colors.paper : colors.paperRaised,
                ),
              ),
            ),
            const SizedBox(width: AppTokens.space16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.profile.fullName,
                    style: AppTypography.h2.copyWith(color: colors.ink),
                  ),
                  const SizedBox(height: AppTokens.space8),
                  Wrap(
                    spacing: AppTokens.space8,
                    runSpacing: AppTokens.space4,
                    children: [
                      Semantics(
                        label: 'Role $_roleLabel',
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppTokens.space8,
                            vertical: AppTokens.space4,
                          ),
                          decoration: BoxDecoration(
                            borderRadius:
                                BorderRadius.circular(AppTokens.radiusXs),
                            border: Border.all(color: colors.ochre),
                          ),
                          child: Text(
                            _roleLabel,
                            style: AppTypography.label
                                .copyWith(color: colors.ochreInk),
                          ),
                        ),
                      ),
                      if (widget.profile.deletionRequestedAt != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppTokens.space8,
                            vertical: AppTokens.space4,
                          ),
                          decoration: BoxDecoration(
                            borderRadius:
                                BorderRadius.circular(AppTokens.radiusXs),
                            color: colors.rustSoft,
                          ),
                          child: Text(
                            'DELETION PENDING',
                            style: AppTypography.label
                                .copyWith(color: colors.rust),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppTokens.space16),
        if (stacked)
          _ReadOnlyStatusRow(label: 'Account status', value: _statusLabel)
        else
          LedgerRow(label: 'Account status', value: _statusLabel),
        const SizedBox(height: AppTokens.space24),
        Focus(
          skipTraversal: true,
          onFocusChange: (focused) {
            if (!focused) controller.validateFullName();
          },
          child: AppTextField(
            label: 'Full name',
            controller: _nameController,
            maxLength: 80,
            enabled: !state.saving,
            error: state.fullNameError,
            onChanged: controller.setFullName,
            textInputAction: TextInputAction.next,
          ),
        ),
        const SizedBox(height: AppTokens.space12),
        Focus(
          skipTraversal: true,
          onFocusChange: (focused) {
            if (!focused) controller.validatePhone();
          },
          child: AppTextField(
            label: 'Phone',
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            maxLength: 16,
            enabled: !state.saving,
            error: state.phoneError,
            onChanged: controller.setPhone,
            textInputAction: TextInputAction.done,
          ),
        ),
        const SizedBox(height: AppTokens.space12),
        IgnorePointer(
          ignoring: state.saving,
          child: AreaDropdown(
            value: state.area,
            onChanged: controller.setArea,
            label: 'Area',
          ),
        ),
        const SizedBox(height: AppTokens.space12),
        AppTextField(
          label: 'City',
          controller: _cityController,
          enabled: false,
        ),
        if (state.failure != null) ...[
          const SizedBox(height: AppTokens.space16),
          _ProfileFailureBanner(failure: state.failure!),
        ],
        const SizedBox(height: AppTokens.space24),
        PrimaryButton(
          label: 'Save changes',
          loading: state.saving,
          onPressed: state.saving ? null : widget.onSave,
        ),
        if (_isCollector) ...[
          const SizedBox(height: AppTokens.space24),
          const PerforatedDivider(),
          const SizedBox(height: AppTokens.space16),
          _CollectorStats(profile: widget.profile),
        ],
        const SizedBox(height: AppTokens.space24),
        const PerforatedDivider(),
        const SizedBox(height: AppTokens.space16),
        const SectionHeader(kicker: 'PREFERENCES', title: 'Appearance'),
        const SizedBox(height: AppTokens.space12),
        SegmentedControl<AppThemePreference>(
          semanticLabel: 'Theme',
          value: settings.themePreference,
          options: const [
            (value: AppThemePreference.system, label: 'System'),
            (value: AppThemePreference.light, label: 'Light'),
            (value: AppThemePreference.dark, label: 'Dark'),
          ],
          onChanged: settingsController.setTheme,
        ),
        const SizedBox(height: AppTokens.space24),
        const SectionHeader(kicker: 'ALERTS', title: 'Notifications'),
        const SizedBox(height: AppTokens.space4),
        Text(
          'Choose what you want to hear about. Preferences are saved on this '
          'device; push notifications are not enabled in this version.',
          style: AppTypography.caption.copyWith(color: colors.inkMuted),
        ),
        const SizedBox(height: AppTokens.space8),
        _SettingSwitch(
          title: 'Pickup updates',
          subtitle: 'Status changes on your pickups',
          value: settings.bookingUpdates,
          onChanged: settingsController.setBookingUpdates,
        ),
        _SettingSwitch(
          title: 'Pickup reminders',
          subtitle: 'A reminder on the day of pickup',
          value: settings.pickupReminders,
          onChanged: settingsController.setPickupReminders,
        ),
        _SettingSwitch(
          title: 'Price alerts',
          subtitle: 'When reference rates change',
          value: settings.priceAlerts,
          onChanged: settingsController.setPriceAlerts,
        ),
        const SizedBox(height: AppTokens.space24),
        const PerforatedDivider(),
        const SizedBox(height: AppTokens.space16),
        _ProfileLinkTile(
          icon: Icons.notifications_none,
          title: 'Activity & notifications',
          subtitle:
              unread > 0 ? '$unread unread' : 'Pickup and account updates',
          onTap: () => context.push(AppRoutes.activity),
        ),
        if (!_isCollector)
          _ProfileLinkTile(
            icon: Icons.bookmark_border,
            title: 'Saved addresses',
            subtitle: 'Reuse your home or shop address',
            onTap: () => context.push(AppRoutes.customerAddresses),
          ),
        _ProfileLinkTile(
          icon: Icons.help_outline,
          title: 'Help & FAQ',
          subtitle: _isCollector
              ? 'How pickups and earnings work'
              : 'Rates, estimates and receipts',
          onTap: () => context.push(AppRoutes.help),
        ),
        _ProfileLinkTile(
          icon: Icons.support_agent_outlined,
          title: 'Contact support',
          subtitle: 'Questions, issues or account deletion',
          onTap: () => context.push(AppRoutes.support),
        ),
        _ProfileLinkTile(
          icon: Icons.privacy_tip_outlined,
          title: 'Privacy policy',
          onTap: () => context.push(AppRoutes.privacy),
        ),
        _ProfileLinkTile(
          icon: Icons.description_outlined,
          title: 'Terms of use',
          onTap: () => context.push(AppRoutes.terms),
        ),
        const SizedBox(height: AppTokens.space16),
        const PerforatedDivider(),
        const SizedBox(height: AppTokens.space16),
        const AdminEntryButton(),
        SecondaryButton(
          label: 'Sign out',
          icon: Icons.logout,
          danger: true,
          onPressed: state.saving ? null : widget.onSignOut,
        ),
      ],
    );
  }
}

class _SettingSwitch extends StatelessWidget {
  const _SettingSwitch({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    return SwitchListTile.adaptive(
      contentPadding: EdgeInsets.zero,
      title: Text(title,
          style: AppTypography.bodyStrong.copyWith(color: colors.ink)),
      subtitle: Text(
        subtitle,
        style: AppTypography.caption.copyWith(color: colors.inkMuted),
      ),
      value: value,
      onChanged: (next) {
        AppHaptics.tap();
        onChanged(next);
      },
    );
  }
}

class _ProfileLinkTile extends StatelessWidget {
  const _ProfileLinkTile({
    required this.icon,
    required this.title,
    this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    return Semantics(
      button: true,
      label: subtitle == null ? title : '$title, $subtitle',
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            AppHaptics.tap();
            onTap();
          },
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppTokens.space8),
              child: Row(
                children: [
                  Icon(icon, size: 22, color: colors.inkSoft),
                  const SizedBox(width: AppTokens.space12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: AppTypography.bodyStrong
                              .copyWith(color: colors.ink),
                        ),
                        if (subtitle != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            subtitle!,
                            style: AppTypography.caption
                                .copyWith(color: colors.inkMuted),
                          ),
                        ],
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right, color: colors.inkMuted),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CollectorStats extends ConsumerWidget {
  const _CollectorStats({required this.profile});
  final Profile profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    final stats = ref.watch(collectorProfileStatsProvider);
    final approved = profile.accountStatus == AccountStatus.active;
    final memberSince = profile.createdAt ?? profile.approvedAt;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(kicker: 'KABARIWALA', title: 'Your record'),
        const SizedBox(height: AppTokens.space8),
        stats.when(
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: AppTokens.space8),
            child: SkeletonCard(lines: 2),
          ),
          error: (_, __) => const InfoNote(
            text: 'Could not load your jobs and earnings total right now.',
          ),
          data: (value) => Column(
            children: [
              LedgerRow(
                label: 'Completed jobs',
                value: '${value.completedJobs}',
              ),
              LedgerRow(
                label: 'Total earnings',
                value: Money.format(value.totalPaisa),
                strong: true,
              ),
            ],
          ),
        ),
        LedgerRow(
          label: 'Approval status',
          value: approved ? 'Approved' : 'Pending review',
        ),
        if (memberSince != null)
          LedgerRow(
            label: 'Member since',
            value: Dates.formatDate(memberSince),
          ),
        if (profile.statusReason != null &&
            profile.statusReason!.trim().isNotEmpty) ...[
          const SizedBox(height: AppTokens.space8),
          Text(
            'Admin note: ${profile.statusReason!.trim()}',
            style: AppTypography.caption.copyWith(color: colors.inkMuted),
          ),
        ],
      ],
    );
  }
}

class _ReadOnlyStatusRow extends StatelessWidget {
  const _ReadOnlyStatusRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: colors.rule)),
      ),
      padding: const EdgeInsets.symmetric(vertical: AppTokens.space8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTypography.body.copyWith(color: colors.inkSoft),
          ),
          const SizedBox(height: AppTokens.space4),
          Text(
            value,
            style: AppTypography.bodyStrong.copyWith(color: colors.ink),
          ),
        ],
      ),
    );
  }
}

class _ProfileFailureBanner extends StatelessWidget {
  const _ProfileFailureBanner({required this.failure});

  final AppFailure failure;

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(AppTokens.space12),
        decoration: BoxDecoration(
          color: colors.rustSoft,
          borderRadius: BorderRadius.circular(AppTokens.radiusSm),
          border: Border(left: BorderSide(color: colors.rust, width: 2)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.error_outline, size: 20, color: colors.rust),
            const SizedBox(width: AppTokens.space8),
            Expanded(
              child: Text(
                failure.message,
                style: AppTypography.body.copyWith(color: colors.rust),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
