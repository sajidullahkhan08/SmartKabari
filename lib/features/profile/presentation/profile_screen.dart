import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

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
import '../application/avatar_controller.dart';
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

enum _PhotoAction { camera, gallery, remove }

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

  String get _roleLabel =>
      widget.profile.role == UserRole.customer ? 'CUSTOMER' : 'KABARIWALA';

  String get _statusLabel => switch (widget.profile.accountStatus) {
        AccountStatus.active => 'Active',
        AccountStatus.pending => 'Pending verification',
        AccountStatus.suspended => 'Suspended',
      };

  bool get _isCollector => widget.profile.role == UserRole.collector;

  Future<void> _openPhotoSheet() async {
    final avatar = ref.read(avatarControllerProvider);
    if (avatar.uploading) return;
    if (avatar.failure != null) {
      ref.read(avatarControllerProvider.notifier).clearFailure();
    }
    final action = await showLedgerSheet<_PhotoAction>(
      context: context,
      builder: (_) => _PhotoSheet(hasAvatar: widget.profile.avatarPath != null),
    );
    if (action == null || !mounted) return;
    final controller = ref.read(avatarControllerProvider.notifier);
    switch (action) {
      case _PhotoAction.camera:
        final ok = await controller.pickAndUpload(ImageSource.camera);
        if (ok && mounted) showAppSnack(context, 'Profile photo updated.');
        break;
      case _PhotoAction.gallery:
        final ok = await controller.pickAndUpload(ImageSource.gallery);
        if (ok && mounted) showAppSnack(context, 'Profile photo updated.');
        break;
      case _PhotoAction.remove:
        final confirmed = await showConfirmDialog(
          context,
          title: 'Remove photo?',
          message: 'Your profile will show your initials instead.',
          confirmLabel: 'Remove photo',
          danger: true,
        );
        if (!confirmed || !mounted) return;
        final ok = await controller.remove();
        if (ok && mounted) showAppSnack(context, 'Profile photo removed.');
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = profileEditControllerProvider(widget.profile);
    final state = ref.watch(provider);
    final controller = ref.read(provider.notifier);
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    final settings = ref.watch(settingsControllerProvider);
    final settingsController = ref.read(settingsControllerProvider.notifier);
    final unread = ref.watch(unreadNotificationCountProvider);
    final avatarState = ref.watch(avatarControllerProvider);
    final email = ref.watch(authRepositoryProvider).currentEmail;
    final avatarPath = widget.profile.avatarPath;
    final avatarUrl = avatarPath == null
        ? null
        : ref.watch(avatarUrlProvider(avatarPath)).valueOrNull;
    final profile = widget.profile;
    final memberSince = profile.createdAt ?? profile.approvedAt;

    return ListView(
      padding: const EdgeInsets.only(bottom: AppTokens.space32),
      children: [
        const SizedBox(height: AppTokens.space8),
        _IdentityHeader(
          profile: profile,
          email: email,
          roleLabel: _roleLabel,
          avatarUrl: avatarUrl,
          uploading: avatarState.uploading,
          onPhotoTap: _openPhotoSheet,
        ),
        if (avatarState.failure != null) ...[
          const SizedBox(height: AppTokens.space12),
          StatusBanner(
            tone: BannerTone.error,
            message: avatarState.failure!.message,
          ),
        ],
        const SizedBox(height: AppTokens.space24),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _CardTitle('Personal details'),
              const SizedBox(height: AppTokens.space12),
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
                const SizedBox(height: AppTokens.space12),
                StatusBanner(
                  tone: BannerTone.error,
                  message: state.failure!.message,
                ),
              ],
              const SizedBox(height: AppTokens.space16),
              PrimaryButton(
                label: 'Save changes',
                loading: state.saving,
                onPressed: state.saving ? null : widget.onSave,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.space12),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _CardTitle('Account status'),
              const SizedBox(height: AppTokens.space4),
              LedgerRow(label: 'Status', value: _statusLabel),
              LedgerRow(
                label: 'Role',
                value: _isCollector ? 'Kabariwala' : 'Customer',
              ),
              if (!_isCollector && memberSince != null)
                LedgerRow(
                  label: 'Member since',
                  value: Dates.formatDate(memberSince),
                ),
              if (profile.statusUpdatedAt != null)
                LedgerRow(
                  label: 'Last updated',
                  value: Dates.formatDate(profile.statusUpdatedAt!),
                ),
              if (!_isCollector &&
                  profile.statusReason != null &&
                  profile.statusReason!.trim().isNotEmpty) ...[
                const SizedBox(height: AppTokens.space8),
                InfoNote(
                  icon: Icons.warning_amber_outlined,
                  text: 'Admin note: ${profile.statusReason!.trim()}',
                ),
              ],
            ],
          ),
        ),
        if (_isCollector) ...[
          const SizedBox(height: AppTokens.space24),
          _CollectorStats(profile: profile),
        ],
        const SizedBox(height: AppTokens.space32),
        const SectionHeader(kicker: 'PREFERENCES', title: 'App & alerts'),
        const SizedBox(height: AppTokens.space12),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _CardTitle('Appearance'),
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
            ],
          ),
        ),
        const SizedBox(height: AppTokens.space12),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _CardTitle('Notifications'),
              const SizedBox(height: AppTokens.space4),
              Text(
                'Choose what you want to hear about. Preferences are saved on '
                'this device; push notifications are not enabled in this '
                'version.',
                style: AppTypography.caption.copyWith(color: colors.inkMuted),
              ),
              const SizedBox(height: AppTokens.space4),
              _SettingSwitch(
                title: 'Pickup updates',
                subtitle: 'Status changes on your pickups',
                value: settings.bookingUpdates,
                onChanged: settingsController.setBookingUpdates,
              ),
              Container(height: 1, color: colors.rule),
              _SettingSwitch(
                title: 'Pickup reminders',
                subtitle: 'A reminder on the day of pickup',
                value: settings.pickupReminders,
                onChanged: settingsController.setPickupReminders,
              ),
              Container(height: 1, color: colors.rule),
              _SettingSwitch(
                title: 'Price alerts',
                subtitle: 'When reference rates change',
                value: settings.priceAlerts,
                onChanged: settingsController.setPriceAlerts,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.space32),
        const SectionHeader(kicker: 'MORE', title: 'Help & info'),
        const SizedBox(height: AppTokens.space12),
        AppCard(
          padding: const EdgeInsets.symmetric(
            horizontal: AppTokens.space12,
            vertical: AppTokens.space4,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _ProfileLinkTile(
                icon: Icons.notifications_none,
                title: 'Activity & notifications',
                subtitle: unread > 0
                    ? '$unread unread'
                    : 'Pickup and account updates',
                onTap: () => context.push(AppRoutes.activity),
              ),
              const PerforatedDivider(),
              if (!_isCollector) ...[
                _ProfileLinkTile(
                  icon: Icons.bookmark_border,
                  title: 'Saved addresses',
                  subtitle: 'Reuse your home or shop address',
                  onTap: () => context.push(AppRoutes.customerAddresses),
                ),
                const PerforatedDivider(),
              ],
              _ProfileLinkTile(
                icon: Icons.help_outline,
                title: 'Help & FAQ',
                subtitle: _isCollector
                    ? 'How pickups and earnings work'
                    : 'Rates, estimates and receipts',
                onTap: () => context.push(AppRoutes.help),
              ),
              const PerforatedDivider(),
              _ProfileLinkTile(
                icon: Icons.support_agent_outlined,
                title: 'Contact support',
                subtitle: 'Questions, issues or account deletion',
                onTap: () => context.push(AppRoutes.support),
              ),
              const PerforatedDivider(),
              _ProfileLinkTile(
                icon: Icons.privacy_tip_outlined,
                title: 'Privacy policy',
                onTap: () => context.push(AppRoutes.privacy),
              ),
              const PerforatedDivider(),
              _ProfileLinkTile(
                icon: Icons.description_outlined,
                title: 'Terms of use',
                onTap: () => context.push(AppRoutes.terms),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.space16),
        const AdminEntryButton(),
        const SizedBox(height: AppTokens.space4),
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

class _CardTitle extends StatelessWidget {
  const _CardTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    return Text(
      text,
      style: AppTypography.title.copyWith(color: colors.ink),
    );
  }
}

class _IdentityHeader extends StatelessWidget {
  const _IdentityHeader({
    required this.profile,
    required this.email,
    required this.roleLabel,
    required this.avatarUrl,
    required this.uploading,
    required this.onPhotoTap,
  });

  final Profile profile;
  final String? email;
  final String roleLabel;
  final String? avatarUrl;
  final bool uploading;
  final VoidCallback onPhotoTap;

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    final contact = (email == null || email!.trim().isEmpty)
        ? profile.phone
        : '${profile.phone} \u00b7 ${email!.trim()}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        ProfileAvatar(
          initials: initialsFor(profile.fullName),
          url: avatarUrl,
          size: 96,
          uploading: uploading,
          showCameraBadge: !uploading,
          semanticLabel: 'Change profile photo',
          onTap: uploading ? null : onPhotoTap,
        ),
        const SizedBox(height: AppTokens.space12),
        Text(
          profile.fullName,
          textAlign: TextAlign.center,
          style: AppTypography.h2.copyWith(color: colors.ink),
        ),
        const SizedBox(height: AppTokens.space8),
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppTokens.space8,
          runSpacing: AppTokens.space4,
          children: [
            Semantics(
              label: 'Role $roleLabel',
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTokens.space8,
                  vertical: AppTokens.space4,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppTokens.radiusXs),
                  border: Border.all(color: colors.ochre),
                ),
                child: Text(
                  roleLabel,
                  style: AppTypography.label.copyWith(color: colors.ochreInk),
                ),
              ),
            ),
            StampChip.account(
              accountStatus: profile.accountStatus,
              compact: true,
            ),
            if (profile.deletionRequestedAt != null)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTokens.space8,
                  vertical: AppTokens.space4,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppTokens.radiusXs),
                  color: colors.rustSoft,
                ),
                child: Text(
                  'DELETION PENDING',
                  style: AppTypography.label.copyWith(color: colors.rust),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppTokens.space8),
        Text(
          contact,
          textAlign: TextAlign.center,
          style: AppTypography.caption.copyWith(color: colors.inkSoft),
        ),
        const SizedBox(height: AppTokens.space4),
        TextButton(
          onPressed: uploading ? null : onPhotoTap,
          style: TextButton.styleFrom(
            foregroundColor: colors.moss,
            minimumSize: const Size(48, 40),
            padding: const EdgeInsets.symmetric(horizontal: AppTokens.space12),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            textStyle: AppTypography.caption.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          child: Text(uploading ? 'Uploading\u2026' : 'Change photo'),
        ),
      ],
    );
  }
}

class _PhotoSheet extends StatelessWidget {
  const _PhotoSheet({required this.hasAvatar});
  final bool hasAvatar;

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppTokens.space16,
        AppTokens.space12,
        AppTokens.space16,
        AppTokens.space24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Profile photo',
            style: AppTypography.h2.copyWith(color: colors.ink),
          ),
          const SizedBox(height: AppTokens.space4),
          Text(
            'Use the camera or pick a photo from your gallery.',
            style: AppTypography.caption.copyWith(color: colors.inkMuted),
          ),
          const SizedBox(height: AppTokens.space12),
          _PhotoOption(
            icon: Icons.photo_camera_outlined,
            label: 'Take photo',
            onTap: () => Navigator.of(context).pop(_PhotoAction.camera),
          ),
          _PhotoOption(
            icon: Icons.photo_library_outlined,
            label: 'Choose from gallery',
            onTap: () => Navigator.of(context).pop(_PhotoAction.gallery),
          ),
          if (hasAvatar)
            _PhotoOption(
              icon: Icons.delete_outline,
              label: 'Remove photo',
              destructive: true,
              onTap: () => Navigator.of(context).pop(_PhotoAction.remove),
            ),
          const SizedBox(height: AppTokens.space12),
          SecondaryButton(
            label: 'Cancel',
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }
}

class _PhotoOption extends StatelessWidget {
  const _PhotoOption({
    required this.icon,
    required this.label,
    required this.onTap,
    this.destructive = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    final tint = destructive ? colors.rust : colors.ink;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppTokens.space8),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 22,
                  color: destructive ? colors.rust : colors.moss,
                ),
                const SizedBox(width: AppTokens.space12),
                Expanded(
                  child: Text(
                    label,
                    style: AppTypography.bodyStrong.copyWith(color: tint),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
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
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader(kicker: 'KABARIWALA', title: 'Your record'),
        const SizedBox(height: AppTokens.space12),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              stats.when(
                loading: () => const Padding(
                  padding: EdgeInsets.symmetric(vertical: AppTokens.space8),
                  child: LoadingBlock(lines: 2),
                ),
                error: (_, __) => const Padding(
                  padding: EdgeInsets.only(bottom: AppTokens.space8),
                  child: InfoNote(
                    text:
                        'Could not load your jobs and earnings total right now.',
                  ),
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
          ),
        ),
      ],
    );
  }
}
