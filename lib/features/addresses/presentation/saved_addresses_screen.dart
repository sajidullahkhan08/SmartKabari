import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/areas.dart';
import '../../../core/error/app_failure.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/validators/validators.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/models/saved_address.dart';
import '../application/saved_addresses_controller.dart';

class SavedAddressesScreen extends ConsumerWidget {
  const SavedAddressesScreen({super.key});

  Future<void> _edit(
    BuildContext context,
    WidgetRef ref, {
    SavedAddress? existing,
  }) async {
    final saved = await showLedgerSheet<bool>(
      context: context,
      builder: (_) => _AddressSheet(existing: existing),
    );
    if (saved == true && context.mounted) {
      showAppSnack(
          context, existing == null ? 'Address saved.' : 'Address updated.');
    }
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    SavedAddress address,
  ) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete this address?',
      message: 'Saved address "${address.label}" will be removed.',
      confirmLabel: 'Delete',
      danger: true,
    );
    if (!confirmed || !context.mounted) return;
    try {
      await ref.read(savedAddressesProvider.notifier).delete(address.id);
      if (context.mounted) showAppSnack(context, 'Address deleted.');
    } on AppFailure catch (failure) {
      if (context.mounted) {
        showAppSnack(context, failure.message, isError: true);
      }
    } catch (_) {
      if (context.mounted) {
        showAppSnack(context, 'Could not delete the address.', isError: true);
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final addresses = ref.watch(savedAddressesProvider);

    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    return PaperScaffold(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(
            kicker: 'ADDRESSES',
            title: 'Saved addresses',
            onBack: () => Navigator.of(context).maybePop(),
            bottomGap: AppTokens.space16,
            action: IconButton(
              tooltip: 'Add address',
              onPressed: () => _edit(context, ref),
              icon: Icon(Icons.add, color: colors.ink),
            ),
          ),
          Expanded(
            child: addresses.when(
              loading: () => ListView(
                children: const [
                  SkeletonCard(lines: 3),
                  SizedBox(height: AppTokens.space12),
                  SkeletonCard(lines: 3),
                ],
              ),
              error: (error, _) => ErrorState(
                failure: error is AppFailure
                    ? error
                    : const AppFailure(
                        code: 'ADDRESSES',
                        message: 'We could not load your saved addresses.',
                        isRetryable: true,
                      ),
                onRetry: () => ref.invalidate(savedAddressesProvider),
              ),
              data: (list) {
                if (list.isEmpty) {
                  return EmptyState(
                    icon: Icons.bookmark_border,
                    title: 'No saved addresses',
                    message:
                        'Save your home or shop address once and reuse it when booking a pickup.',
                    actionLabel: 'Add address',
                    onAction: () => _edit(context, ref),
                  );
                }
                return RefreshIndicator(
                  onRefresh: () =>
                      ref.read(savedAddressesProvider.notifier).refresh(),
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.only(bottom: AppTokens.space24),
                    children: [
                      for (final address in list)
                        Padding(
                          padding:
                              const EdgeInsets.only(bottom: AppTokens.space12),
                          child: AppCard(
                            padding: const EdgeInsets.fromLTRB(
                              AppTokens.space16,
                              AppTokens.space12,
                              AppTokens.space4,
                              AppTokens.space12,
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        address.label,
                                        style: AppTypography.title
                                            .copyWith(color: colors.ink),
                                      ),
                                      const SizedBox(height: AppTokens.space4),
                                      Text(
                                        address.addressLine,
                                        style: AppTypography.body
                                            .copyWith(color: colors.inkSoft),
                                      ),
                                      const SizedBox(height: AppTokens.space4),
                                      Text(
                                        '${address.area} \u00b7 ${address.city}',
                                        style: AppTypography.caption.copyWith(
                                          color: colors.inkMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Edit ${address.label}',
                                  onPressed: () =>
                                      _edit(context, ref, existing: address),
                                  icon: Icon(
                                    Icons.edit_outlined,
                                    color: colors.ink,
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Delete ${address.label}',
                                  onPressed: () =>
                                      _delete(context, ref, address),
                                  icon: Icon(
                                    Icons.delete_outline,
                                    color: colors.inkSoft,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      if (list.length < 10)
                        SecondaryButton(
                          label: 'Add address',
                          icon: Icons.add,
                          onPressed: () => _edit(context, ref),
                        ),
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

class _AddressSheet extends ConsumerStatefulWidget {
  const _AddressSheet({this.existing});
  final SavedAddress? existing;

  @override
  ConsumerState<_AddressSheet> createState() => _AddressSheetState();
}

class _AddressSheetState extends ConsumerState<_AddressSheet> {
  late final _label = TextEditingController(text: widget.existing?.label ?? '');
  late final _line =
      TextEditingController(text: widget.existing?.addressLine ?? '');
  late String? _area = widget.existing?.area;
  String? _labelError;
  String? _lineError;
  String? _areaError;
  String? _formError;
  bool _saving = false;

  @override
  void dispose() {
    _label.dispose();
    _line.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final label = _label.text.trim();
    final line = _line.text.trim();
    final labelError = label.isEmpty || label.length > 40
        ? 'Enter a short label (1-40 characters).'
        : null;
    final lineError = Validators.address(line)
        ? null
        : 'Enter the street address and house or shop number.';
    final areaError = _area == null || _area!.trim().isEmpty
        ? 'Choose your area.'
        : Validators.areaError(_area);
    setState(() {
      _labelError = labelError;
      _lineError = lineError;
      _areaError = areaError;
      _formError = null;
    });
    if (labelError != null || lineError != null || areaError != null) return;

    setState(() => _saving = true);
    try {
      await ref.read(savedAddressesProvider.notifier).save(
            id: widget.existing?.id,
            label: label,
            addressLine: line,
            area: _area!,
          );
      if (mounted) Navigator.of(context).pop(true);
    } on AppFailure catch (failure) {
      if (mounted) setState(() => _formError = failure.message);
    } catch (_) {
      if (mounted) {
        setState(
            () => _formError = 'Could not save the address. Please retry.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    return Padding(
      padding: EdgeInsets.only(
        left: AppTokens.space16,
        right: AppTokens.space16,
        top: AppTokens.space16,
        bottom: MediaQuery.viewInsetsOf(context).bottom + AppTokens.space16,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.existing == null ? 'Add address' : 'Edit address',
              style: AppTypography.h2.copyWith(color: colors.ink),
            ),
            const SizedBox(height: AppTokens.space12),
            AppTextField(
              label: 'Label',
              controller: _label,
              maxLength: 40,
              enabled: !_saving,
              error: _labelError,
              helper: 'For example Home or Shop',
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: AppTokens.space12),
            AppTextField(
              label: 'Address',
              controller: _line,
              maxLines: 2,
              maxLength: 160,
              enabled: !_saving,
              error: _lineError,
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: AppTokens.space12),
            AreaDropdown(
              value: _area,
              label: 'Area',
              onChanged: (value) {
                if (!_saving) setState(() => _area = value);
              },
            ),
            if (_areaError != null) ...[
              const SizedBox(height: AppTokens.space4),
              Text(
                _areaError!,
                style: AppTypography.caption.copyWith(color: colors.rust),
              ),
            ],
            const SizedBox(height: AppTokens.space8),
            const LedgerRow(label: 'City', value: 'Islamabad'),
            if (_formError != null) ...[
              const SizedBox(height: AppTokens.space12),
              StatusBanner(message: _formError!, tone: BannerTone.error),
            ],
            const SizedBox(height: AppTokens.space16),
            Row(
              children: [
                Expanded(
                  child: PrimaryButton(
                    label: widget.existing == null
                        ? 'Save address'
                        : 'Update address',
                    loading: _saving,
                    onPressed: _saving ? null : _submit,
                  ),
                ),
                const SizedBox(width: AppTokens.space12),
                Expanded(
                  child: SecondaryButton(
                    label: 'Cancel',
                    onPressed:
                        _saving ? null : () => Navigator.of(context).pop(false),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Used in tests to verify area options stay in sync with the shared list.
final savedAddressAreas = Areas.all;
