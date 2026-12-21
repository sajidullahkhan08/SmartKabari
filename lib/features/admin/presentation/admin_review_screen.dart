import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/di/providers.dart';
import '../../../core/error/app_failure.dart';
import '../../../core/formatting/dates.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/enums.dart';
import '../../../domain/models/admin_models.dart';
import '../../auth/presentation/auth_widgets.dart';

enum _AdminTab {
  pending('Pending', AccountStatus.pending),
  active('Active', AccountStatus.active),
  suspended('Suspended', AccountStatus.suspended),
  audit('Audit log', null);

  const _AdminTab(this.label, this.status);
  final String label;
  final AccountStatus? status;
}

/// Hidden admin review console. The route is guarded by server-checked
/// [adminStatusProvider]; every read and write goes through admin-only RPCs
/// that re-check public.is_admin() and append to the audit log.
class AdminReviewScreen extends ConsumerWidget {
  const AdminReviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final admin = ref.watch(adminStatusProvider);
    return admin.when(
      loading: () => const PaperScaffold(
        child: Center(child: LoadingBlock(lines: 5)),
      ),
      error: (_, __) => const _Restricted(),
      data: (isAdmin) => isAdmin ? const _AdminConsole() : const _Restricted(),
    );
  }
}

class _Restricted extends StatelessWidget {
  const _Restricted();

  @override
  Widget build(BuildContext context) => const PaperScaffold(
        child: EmptyState(
          icon: Icons.lock_outline,
          title: 'Admins only',
          message: 'This area is for authorised SmartKabari admins.',
        ),
      );
}

class _AdminConsole extends ConsumerStatefulWidget {
  const _AdminConsole();

  @override
  ConsumerState<_AdminConsole> createState() => _AdminConsoleState();
}

class _AdminConsoleState extends ConsumerState<_AdminConsole> {
  _AdminTab _tab = _AdminTab.pending;
  List<AdminCollector> _collectors = const [];
  List<AdminAuditEntry> _audit = const [];
  bool _loading = true;
  String? _busyId;
  AppFailure? _failure;

  @override
  void initState() {
    super.initState();
    Future.microtask(_reload);
  }

  Future<void> _reload() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _failure = null;
    });
    final repository = ref.read(adminRepositoryProvider);
    final tab = _tab;
    try {
      if (tab == _AdminTab.audit) {
        final rows = await repository.fetchAuditLog();
        if (!mounted || _tab != tab) return;
        setState(() {
          _audit = rows;
          _loading = false;
        });
      } else {
        final rows = await repository.listCollectors(status: tab.status);
        if (!mounted || _tab != tab) return;
        setState(() {
          _collectors = rows;
          _loading = false;
        });
      }
    } catch (error) {
      if (!mounted || _tab != tab) return;
      setState(() {
        _failure = error is AppFailure
            ? error
            : const AppFailure(
                code: 'ADMIN',
                message: 'Could not load the review queue.',
                isRetryable: true,
              );
        _loading = false;
      });
    }
  }

  void _selectTab(_AdminTab tab) {
    if (_tab == tab) return;
    setState(() {
      _tab = tab;
      _collectors = const [];
      _audit = const [];
    });
    _reload();
  }

  Future<void> _startReview(
      AdminCollector collector, AdminReviewAction action) async {
    final reason = await _askReason(collector, action);
    if (reason == null || !mounted) return;
    setState(() => _busyId = collector.id);
    try {
      await ref.read(adminRepositoryProvider).reviewCollector(
            collectorId: collector.id,
            action: action,
            reason: reason,
          );
      if (!mounted) return;
      showAppSnack(
        context,
        '${collector.fullName} ${action.pastTense}. Audit entry recorded.',
      );
    } catch (error) {
      if (!mounted) return;
      showAppSnack(
        context,
        error is AppFailure ? error.message : 'Could not update this account.',
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _busyId = null);
        await _reload();
      }
    }
  }

  Future<String?> _askReason(
      AdminCollector collector, AdminReviewAction action) async {
    return showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _ReasonDialog(collector: collector, action: action),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    final profile = ref.watch(currentProfileProvider).valueOrNull;
    return PaperScaffold(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Back',
                onPressed: () =>
                    context.go(profile?.homeRoute ?? AppRoutes.customerHome),
                icon: const Icon(Icons.arrow_back),
              ),
              const SizedBox(width: AppTokens.space4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ADMIN',
                      style:
                          AppTypography.label.copyWith(color: colors.ochreInk),
                    ),
                    Text(
                      'Kabariwala review',
                      style: AppTypography.h2.copyWith(color: colors.ink),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Refresh',
                onPressed: _loading ? null : _reload,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space12),
          Wrap(
            spacing: AppTokens.space8,
            runSpacing: AppTokens.space8,
            children: [
              for (final tab in _AdminTab.values)
                ChoiceChip(
                  label: Text(tab.label),
                  selected: _tab == tab,
                  onSelected: (_) => _selectTab(tab),
                ),
            ],
          ),
          const SizedBox(height: AppTokens.space12),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _reload,
              child: _buildBody(colors),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(KraftColors colors) {
    if (_loading && _collectors.isEmpty && _audit.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          SizedBox(height: AppTokens.space24),
          Center(child: LoadingBlock(lines: 5)),
        ],
      );
    }
    if (_failure != null) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: AppTokens.space16),
          AuthErrorBanner(message: _failure!.message),
          const SizedBox(height: AppTokens.space16),
          SecondaryButton(label: 'Try again', onPressed: _reload),
        ],
      );
    }
    if (_tab == _AdminTab.audit) {
      if (_audit.isEmpty) {
        return ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: const [
            SizedBox(height: AppTokens.space32),
            EmptyState(
              icon: Icons.receipt_long_outlined,
              title: 'No audit entries yet',
              message:
                  'Every approval, rejection and suspension is recorded here.',
            ),
          ],
        );
      }
      return ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: AppTokens.space24),
        itemCount: _audit.length,
        separatorBuilder: (_, __) => const SizedBox(height: AppTokens.space12),
        itemBuilder: (_, index) => _AuditCard(entry: _audit[index]),
      );
    }
    if (_collectors.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: AppTokens.space32),
          EmptyState(
            icon: Icons.inbox_outlined,
            title: 'No ${_tab.label.toLowerCase()} accounts',
            message: 'Collector accounts in this state will appear here.',
          ),
        ],
      );
    }
    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: AppTokens.space24),
      itemCount: _collectors.length,
      separatorBuilder: (_, __) => const SizedBox(height: AppTokens.space12),
      itemBuilder: (_, index) {
        final collector = _collectors[index];
        return _CollectorCard(
          collector: collector,
          busy: _busyId == collector.id,
          onAction: (action) => _startReview(collector, action),
        );
      },
    );
  }
}

class _ReasonDialog extends StatefulWidget {
  const _ReasonDialog({required this.collector, required this.action});

  final AdminCollector collector;
  final AdminReviewAction action;

  @override
  State<_ReasonDialog> createState() => _ReasonDialogState();
}

class _ReasonDialogState extends State<_ReasonDialog> {
  final _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _controller.text.trim();
    if (text.length < 3 || text.length > 300) {
      setState(() => _error = 'Enter a reason between 3 and 300 characters.');
      return;
    }
    Navigator.of(context).pop(text);
  }

  @override
  Widget build(BuildContext context) {
    final collector = widget.collector;
    final area = collector.area?.trim();
    return AlertDialog(
      title: Text('${widget.action.label} ${collector.fullName}?'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${collector.email}\n${collector.city}'
              '${area == null || area.isEmpty ? '' : ' · $area'}',
              style: AppTypography.body,
            ),
            const SizedBox(height: AppTokens.space12),
            AppTextField(
              label: 'Reason (required)',
              controller: _controller,
              error: _error,
              maxLength: 300,
              helper: 'Recorded in the admin audit log.',
              textInputAction: TextInputAction.done,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: _submit,
          child: Text(widget.action.label),
        ),
      ],
    );
  }
}

class _CollectorCard extends StatelessWidget {
  const _CollectorCard({
    required this.collector,
    required this.busy,
    required this.onAction,
  });

  final AdminCollector collector;
  final bool busy;
  final ValueChanged<AdminReviewAction> onAction;

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    final area = collector.area?.trim();
    return Container(
      padding: const EdgeInsets.all(AppTokens.space12),
      decoration: BoxDecoration(
        color: colors.paperRaised,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        border: Border.all(color: colors.rule),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  collector.fullName,
                  style: AppTypography.title.copyWith(color: colors.ink),
                ),
              ),
              const SizedBox(width: AppTokens.space8),
              _StatusChip(status: collector.accountStatus),
            ],
          ),
          const SizedBox(height: AppTokens.space4),
          Text(
            collector.email,
            style: AppTypography.body.copyWith(color: colors.inkSoft),
          ),
          const SizedBox(height: AppTokens.space4),
          Text(
            '${collector.phone} · ${collector.city}'
            '${area == null || area.isEmpty ? '' : ' · $area'}',
            style: AppTypography.caption.copyWith(color: colors.inkMuted),
          ),
          const SizedBox(height: AppTokens.space8),
          Wrap(
            spacing: AppTokens.space8,
            runSpacing: AppTokens.space4,
            children: [
              _MetaChip(
                icon: collector.emailVerified
                    ? Icons.verified_outlined
                    : Icons.mark_email_unread_outlined,
                label: collector.emailVerified
                    ? 'Email verified'
                    : 'Email not verified',
                color: collector.emailVerified ? colors.moss : colors.ochreInk,
              ),
              _MetaChip(
                icon: Icons.calendar_today_outlined,
                label: 'Joined ${Dates.formatDate(collector.createdAt)}',
                color: colors.inkSoft,
              ),
              if (collector.approvedAt != null)
                _MetaChip(
                  icon: Icons.how_to_reg_outlined,
                  label: 'Approved ${Dates.formatDate(collector.approvedAt!)}',
                  color: colors.inkSoft,
                ),
            ],
          ),
          if (collector.statusReason != null &&
              collector.statusReason!.trim().isNotEmpty) ...[
            const SizedBox(height: AppTokens.space8),
            Text(
              'Last reason: ${collector.statusReason}',
              style: AppTypography.caption.copyWith(color: colors.inkSoft),
            ),
          ],
          const SizedBox(height: AppTokens.space12),
          switch (collector.accountStatus) {
            AccountStatus.pending => Row(
                children: [
                  Expanded(
                    child: SecondaryButton(
                      label: 'Reject',
                      danger: true,
                      onPressed: busy
                          ? null
                          : () => onAction(AdminReviewAction.reject),
                    ),
                  ),
                  const SizedBox(width: AppTokens.space8),
                  Expanded(
                    child: PrimaryButton(
                      label: 'Approve',
                      loading: busy,
                      onPressed: busy
                          ? null
                          : () => onAction(AdminReviewAction.approve),
                    ),
                  ),
                ],
              ),
            AccountStatus.active => SecondaryButton(
                label: 'Suspend',
                danger: true,
                onPressed:
                    busy ? null : () => onAction(AdminReviewAction.suspend),
              ),
            AccountStatus.suspended => SecondaryButton(
                label: 'Reactivate',
                icon: Icons.restart_alt,
                onPressed:
                    busy ? null : () => onAction(AdminReviewAction.reactivate),
              ),
          },
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});
  final AccountStatus status;

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    final color = switch (status) {
      AccountStatus.pending => colors.ochreInk,
      AccountStatus.active => colors.moss,
      AccountStatus.suspended => colors.rust,
    };
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTokens.space8,
        vertical: AppTokens.space4,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppTokens.radiusXs),
        border: Border.all(color: color),
      ),
      child: Text(
        status.name.toUpperCase(),
        style: AppTypography.label.copyWith(color: color, fontSize: 10),
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: AppTokens.space4),
          Text(label, style: AppTypography.caption.copyWith(color: color)),
        ],
      );
}

class _AuditCard extends StatelessWidget {
  const _AuditCard({required this.entry});
  final AdminAuditEntry entry;

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    final when =
        DateFormat('d MMM y · HH:mm').format(entry.createdAt.toLocal());
    return Container(
      padding: const EdgeInsets.all(AppTokens.space12),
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
              Expanded(
                child: Text(
                  '${entry.action.label}: ${entry.targetLabel}',
                  style: AppTypography.bodyStrong.copyWith(color: colors.ink),
                ),
              ),
              Text(when,
                  style:
                      AppTypography.caption.copyWith(color: colors.inkMuted)),
            ],
          ),
          const SizedBox(height: AppTokens.space4),
          Text(
            '${entry.oldStatus.name} → ${entry.newStatus.name} · by ${entry.adminLabel}',
            style: AppTypography.caption.copyWith(color: colors.inkSoft),
          ),
          const SizedBox(height: AppTokens.space4),
          Text(
            entry.reason,
            style: AppTypography.body.copyWith(color: colors.ink),
          ),
        ],
      ),
    );
  }
}
