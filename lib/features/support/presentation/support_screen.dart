import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/error/app_failure.dart';
import '../../../core/formatting/dates.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/models/support_request.dart';
import '../application/support_controller.dart';

const _categories = [
  (wire: 'account', label: 'Account'),
  (wire: 'pickup', label: 'Pickup'),
  (wire: 'payment', label: 'Payment'),
  (wire: 'bug', label: 'App problem'),
  (wire: 'other', label: 'Other'),
];

String supportStatusLabel(String status) => switch (status) {
      'open' => 'Open',
      'in_review' => 'In review',
      'resolved' => 'Resolved',
      _ => status,
    };

/// Contact support, see past requests, and manage account deletion.
class SupportScreen extends ConsumerStatefulWidget {
  const SupportScreen({super.key});

  @override
  ConsumerState<SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends ConsumerState<SupportScreen> {
  final _subject = TextEditingController();
  final _message = TextEditingController();
  String _category = 'pickup';
  String? _subjectError;
  String? _messageError;
  bool _sending = false;
  bool _deletionBusy = false;

  @override
  void dispose() {
    _subject.dispose();
    _message.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final subject = _subject.text.trim();
    final message = _message.text.trim();
    final subjectError = subject.length < 3 || subject.length > 120
        ? 'Enter a subject between 3 and 120 characters.'
        : null;
    final messageError = message.length < 10 || message.length > 1000
        ? 'Describe the issue in 10 to 1000 characters.'
        : null;
    setState(() {
      _subjectError = subjectError;
      _messageError = messageError;
    });
    if (subjectError != null || messageError != null) return;

    setState(() => _sending = true);
    try {
      await ref.read(supportControllerProvider.notifier).create(
            category: _category,
            subject: subject,
            message: message,
          );
      if (!mounted) return;
      _subject.clear();
      _message.clear();
      AppHaptics.success();
      showAppSnack(context, 'Support request sent. We will reply in Activity.');
    } on AppFailure catch (failure) {
      if (mounted) showAppSnack(context, failure.message, isError: true);
    } catch (_) {
      if (mounted) {
        showAppSnack(context, 'Could not send your request. Please retry.',
            isError: true);
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _requestDeletion() async {
    final reason = await showLedgerSheet<String>(
      context: context,
      builder: (_) => const _DeletionSheet(),
    );
    if (reason == null || !mounted) return;
    setState(() => _deletionBusy = true);
    try {
      await ref
          .read(supportControllerProvider.notifier)
          .requestDeletion(reason);
      if (mounted) {
        showAppSnack(
          context,
          'Account deletion requested. Support will review it.',
        );
      }
    } on AppFailure catch (failure) {
      if (mounted) showAppSnack(context, failure.message, isError: true);
    } catch (_) {
      if (mounted) {
        showAppSnack(context, 'Could not send the request. Please retry.',
            isError: true);
      }
    } finally {
      if (mounted) setState(() => _deletionBusy = false);
    }
  }

  Future<void> _cancelDeletion() async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Keep your account?',
      message: 'Your pending deletion request will be cancelled.',
      confirmLabel: 'Keep account',
    );
    if (!confirmed || !mounted) return;
    setState(() => _deletionBusy = true);
    try {
      await ref.read(supportControllerProvider.notifier).cancelDeletion();
      if (mounted) showAppSnack(context, 'Deletion request cancelled.');
    } on AppFailure catch (failure) {
      if (mounted) showAppSnack(context, failure.message, isError: true);
    } catch (_) {
      if (mounted) {
        showAppSnack(context, 'Could not cancel the request.', isError: true);
      }
    } finally {
      if (mounted) setState(() => _deletionBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    final requests = ref.watch(supportControllerProvider);
    final profile = ref.watch(currentProfileProvider).valueOrNull;
    final canGoBack = Navigator.of(context).canPop();

    return PaperScaffold(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(
            kicker: 'SUPPORT',
            title: 'Help & support',
            onBack: canGoBack ? () => Navigator.of(context).maybePop() : null,
            bottomGap: AppTokens.space16,
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(bottom: AppTokens.space32),
              children: [
                const SectionHeader(kicker: 'CONTACT', title: 'Send a message'),
                const SizedBox(height: AppTokens.space12),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Category',
                        style:
                            AppTypography.label.copyWith(color: colors.inkSoft),
                      ),
                      const SizedBox(height: AppTokens.space8),
                      Wrap(
                        spacing: AppTokens.space8,
                        runSpacing: AppTokens.space8,
                        children: [
                          for (final category in _categories)
                            ChoiceChip(
                              label: Text(category.label),
                              selected: _category == category.wire,
                              onSelected: _sending
                                  ? null
                                  : (_) =>
                                      setState(() => _category = category.wire),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppTokens.space12),
                      AppTextField(
                        label: 'Subject',
                        controller: _subject,
                        maxLength: 120,
                        enabled: !_sending,
                        error: _subjectError,
                        textInputAction: TextInputAction.next,
                      ),
                      const SizedBox(height: AppTokens.space12),
                      AppTextField(
                        label: 'Message',
                        controller: _message,
                        maxLines: 5,
                        maxLength: 1000,
                        enabled: !_sending,
                        error: _messageError,
                      ),
                      const SizedBox(height: AppTokens.space16),
                      PrimaryButton(
                        label: 'Send to support',
                        icon: Icons.send_outlined,
                        loading: _sending,
                        onPressed: _sending ? null : _submit,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppTokens.space24),
                const SectionHeader(kicker: 'HISTORY', title: 'Your requests'),
                const SizedBox(height: AppTokens.space12),
                requests.when(
                  loading: () => const AppCard(
                    child: LoadingBlock(lines: 2),
                  ),
                  error: (error, _) => AppCard(
                    child: Row(
                      children: [
                        const Expanded(
                          child: InfoNote(
                            text: 'We could not load your support requests.',
                            icon: Icons.cloud_off,
                          ),
                        ),
                        TextButton(
                          onPressed: () =>
                              ref.invalidate(supportControllerProvider),
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                  data: (list) {
                    if (list.isEmpty) {
                      return const InfoNote(
                        text: 'No requests yet. Messages you send appear here.',
                        icon: Icons.support_agent_outlined,
                      );
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final request in list)
                          Padding(
                            padding: const EdgeInsets.only(
                              bottom: AppTokens.space8,
                            ),
                            child: _SupportCard(request: request),
                          ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: AppTokens.space24),
                const PerforatedDivider(),
                const SizedBox(height: AppTokens.space16),
                const SectionHeader(kicker: 'ACCOUNT', title: 'Delete account'),
                const SizedBox(height: AppTokens.space12),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (profile?.deletionRequestedAt != null) ...[
                        StatusBanner(
                          tone: BannerTone.warning,
                          title: 'Deletion requested',
                          message:
                              'Requested on ${Dates.formatDateTime(profile!.deletionRequestedAt!)}. '
                              'Support will contact you before anything is removed. You can '
                              'cancel this request at any time.',
                        ),
                        const SizedBox(height: AppTokens.space12),
                        SecondaryButton(
                          label: 'Cancel deletion request',
                          onPressed: _deletionBusy ? null : _cancelDeletion,
                        ),
                      ] else ...[
                        const InfoNote(
                          text:
                              'Requesting deletion asks support to close your account. '
                              'Your pickup history may be kept where required for records.',
                        ),
                        const SizedBox(height: AppTokens.space12),
                        SecondaryButton(
                          label: 'Request account deletion',
                          icon: Icons.delete_outline,
                          danger: true,
                          onPressed: _deletionBusy ? null : _requestDeletion,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SupportCard extends StatelessWidget {
  const _SupportCard({required this.request});
  final SupportRequest request;

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    final resolved = request.status == 'resolved';
    return AppCard(
      padding: const EdgeInsets.all(AppTokens.space12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  request.subject,
                  style: AppTypography.bodyStrong.copyWith(color: colors.ink),
                ),
              ),
              const SizedBox(width: AppTokens.space8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: resolved ? colors.mossSoft : colors.ochreSoft,
                  borderRadius: BorderRadius.circular(AppTokens.radiusXs),
                ),
                child: Text(
                  supportStatusLabel(request.status),
                  style: AppTypography.label.copyWith(
                    color: resolved ? colors.moss : colors.ochreInk,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space4),
          Text(
            Dates.formatDateTime(request.createdAt),
            style: AppTypography.caption.copyWith(color: colors.inkMuted),
          ),
          const SizedBox(height: AppTokens.space8),
          Text(
            request.message,
            style: AppTypography.body.copyWith(color: colors.inkSoft),
          ),
          if (request.adminNote != null &&
              request.adminNote!.trim().isNotEmpty) ...[
            const SizedBox(height: AppTokens.space8),
            StatusBanner(
              tone: BannerTone.info,
              title: 'Reply from support',
              message: request.adminNote!,
            ),
          ],
        ],
      ),
    );
  }
}

class _DeletionSheet extends StatefulWidget {
  const _DeletionSheet();

  @override
  State<_DeletionSheet> createState() => _DeletionSheetState();
}

class _DeletionSheetState extends State<_DeletionSheet> {
  final _reason = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  void _confirm() {
    final value = _reason.text.trim();
    if (value.length < 10 || value.length > 1000) {
      setState(() => _error = 'Tell us the reason in 10 to 1000 characters.');
      return;
    }
    Navigator.of(context).pop(value);
  }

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
            'Request account deletion',
            style: AppTypography.h2.copyWith(color: colors.ink),
          ),
          const SizedBox(height: AppTokens.space8),
          const InfoNote(
            text:
                'This does not delete your account immediately. Support will review the request and contact you.',
          ),
          const SizedBox(height: AppTokens.space12),
          AppTextField(
            label: 'Reason',
            controller: _reason,
            maxLines: 3,
            maxLength: 1000,
            error: _error,
          ),
          const SizedBox(height: AppTokens.space16),
          PrimaryButton(
            label: 'Send deletion request',
            onPressed: _confirm,
          ),
          const SizedBox(height: AppTokens.space8),
          SecondaryButton(
            label: 'Cancel',
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }
}
