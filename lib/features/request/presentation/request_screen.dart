import 'package:flutter/material.dart' hide Material;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/providers.dart';
import '../../../core/error/app_failure.dart';
import '../../../core/formatting/weight.dart';
import '../../../core/pricing/estimate.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/inputs/booking_item_input.dart';
import '../../../domain/models/material.dart';
import '../../../domain/models/saved_address.dart';
import '../../addresses/application/saved_addresses_controller.dart';
import '../../catalog/application/catalog_controller.dart';
import '../../estimate/presentation/widgets/material_picker_sheet.dart';
import '../application/request_form_controller.dart';

class RequestPickupScreen extends StatelessWidget {
  const RequestPickupScreen({super.key, this.initialItems});
  final List<BookingItemInput>? initialItems;

  @override
  Widget build(BuildContext context) => PaperScaffold(
        child: _RequestForm(initialItems: initialItems),
      );
}

class _RequestForm extends ConsumerStatefulWidget {
  const _RequestForm({this.initialItems});
  final List<BookingItemInput>? initialItems;

  @override
  ConsumerState<_RequestForm> createState() => _RequestFormState();
}

class _RequestFormState extends ConsumerState<_RequestForm> {
  late List<BookingItemInput>? _initialItems;
  final _addressController = TextEditingController();
  final _notesController = TextEditingController();

  final _addressFocus = FocusNode();
  final _areaFocus = FocusNode();
  final _scheduleFocus = FocusNode();
  final _itemsFocus = FocusNode();

  final _addressKey = GlobalKey();
  final _areaKey = GlobalKey();
  final _scheduleKey = GlobalKey();
  final _itemsKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _initialItems = widget.initialItems;
  }

  @override
  void didUpdateWidget(covariant _RequestForm oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.initialItems, widget.initialItems)) {
      _initialItems = widget.initialItems;
    }
  }

  @override
  void dispose() {
    _addressController.dispose();
    _notesController.dispose();
    _addressFocus.dispose();
    _areaFocus.dispose();
    _scheduleFocus.dispose();
    _itemsFocus.dispose();
    super.dispose();
  }

  RequestFormController _controller(WidgetRef ref) =>
      ref.read(requestFormControllerProvider(_initialItems).notifier);

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.customerHome);
    }
  }

  Future<void> _openPicker() async {
    final provider = requestFormControllerProvider(_initialItems);
    final state = ref.read(provider);
    if (state.submitting) return;
    if (state.items.length >= 8) {
      showAppSnack(context, 'You can add up to 8 materials.');
      return;
    }
    final materials =
        ref.read(catalogControllerProvider).valueOrNull ?? const <Material>[];
    final picked = await showMaterialPickerSheet(
      context,
      materials: materials,
      selectedIds: state.items.map((item) => item.materialId).toSet(),
    );
    if (picked == null || !mounted) return;
    final added = _controller(ref).addMaterial(picked);
    if (!added && mounted) {
      showAppSnack(context, 'You can add up to 8 materials.');
    }
  }

  Future<void> _submit() async {
    final provider = requestFormControllerProvider(_initialItems);
    final id = await ref.read(provider.notifier).submit();
    if (!mounted) return;
    if (id != null) {
      // Fire and forget; the store already swallows storage failures.
      ref.read(estimateDraftStoreProvider).clear().catchError((_) {});
      context.pushReplacement('${AppRoutes.pickupDetail(id)}?created=1');
      return;
    }
    final state = ref.read(provider);
    if (state.errors.isNotEmpty) {
      _focusAfterFrame(_firstErrorField(state.errors));
      return;
    }
    final failure = state.failure;
    if (failure == null) return;
    switch (failure.code) {
      case 'INVALID_DATE':
      case 'INVALID_SLOT':
        _focusAfterFrame(RequestField.date);
      case 'INVALID_QUANTITY':
        _focusAfterFrame(RequestField.items);
    }
  }

  RequestField? _firstErrorField(Map<RequestField, String> errors) {
    for (final field in const [
      RequestField.address,
      RequestField.area,
      RequestField.date,
      RequestField.slot,
      RequestField.items,
    ]) {
      if (errors.containsKey(field)) return field;
    }
    return null;
  }

  void _focusAfterFrame(RequestField? field) {
    if (field == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final (key, focus) = switch (field) {
        RequestField.address => (_addressKey, _addressFocus),
        RequestField.area => (_areaKey, _areaFocus),
        RequestField.date || RequestField.slot => (
            _scheduleKey,
            _scheduleFocus
          ),
        RequestField.items => (_itemsKey, _itemsFocus),
      };
      final targetContext = key.currentContext;
      if (targetContext != null) {
        Scrollable.ensureVisible(
          targetContext,
          alignment: 0.1,
          duration: AppTokens.durationBase,
          curve: AppTokens.curveEnter,
        );
      }
      focus.requestFocus();
    });
  }

  Future<void> _refreshRates() async {
    _controller(ref).clearFailure();
    ref.invalidate(catalogControllerProvider);
    try {
      await ref.read(catalogControllerProvider.future);
    } catch (_) {
      // The catalogue error banner renders the mapped failure.
    }
  }

  void _retrySubmit() {
    _controller(ref).clearFailure();
    _submit();
  }

  void _applySavedAddress(SavedAddress saved) {
    _addressController.text = saved.addressLine;
    _controller(ref).setAddress(saved.addressLine);
    _controller(ref).setArea(saved.area);
    FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final provider = requestFormControllerProvider(_initialItems);
    final state = ref.watch(provider);
    final catalog = ref.watch(catalogControllerProvider);
    final materials = catalog.valueOrNull;

    if (materials == null) {
      return catalog.when(
        loading: () => const LoadingBlock(lines: 6),
        error: (error, _) => ErrorState(
          failure: error is AppFailure
              ? error
              : const AppFailure(
                  code: 'CATALOG',
                  message: 'We could not load the reference prices.',
                  isRetryable: true,
                ),
          onRetry: () => ref.invalidate(catalogControllerProvider),
        ),
        data: (_) => const LoadingBlock(lines: 6),
      );
    }

    final byId = {for (final material in materials) material.id: material};
    final prices = {
      for (final material in materials) material.id: material.pricePerKgPaisa,
    };
    final totalGrams = state.items.fold<int>(
      0,
      (sum, item) => sum + item.grams,
    );
    final estimatePaisa = Pricing.totalPaisa(state.items, prices);
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;

    final catalogFailure = catalog.error;
    final failure = state.failure;

    return Column(
      children: [
        Expanded(
          child: AbsorbPointer(
            absorbing: state.submitting,
            child: ListView(
              padding: const EdgeInsets.only(bottom: AppTokens.space24),
              children: [
                PageHeader(
                  kicker: 'NEW PICKUP',
                  title: 'Request a pickup',
                  onBack: _back,
                  bottomGap: AppTokens.space16,
                ),
                if (catalog.hasError && !catalog.isLoading) ...[
                  StatusBanner(
                    tone: BannerTone.error,
                    message: (catalogFailure is AppFailure
                            ? catalogFailure
                            : const AppFailure(
                                code: 'CATALOG',
                                message: 'We could not refresh the rates.',
                                isRetryable: true,
                              ))
                        .message,
                    actionLabel: 'Try again',
                    onAction: () => ref.invalidate(catalogControllerProvider),
                  ),
                  const SizedBox(height: AppTokens.space16),
                ],
                _FormCard(
                  title: 'Pickup address',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ..._savedAddressChips(ref),
                      Focus(
                        focusNode: _addressFocus,
                        skipTraversal: true,
                        onFocusChange: (focused) {
                          if (!focused) _controller(ref).validateAddress();
                        },
                        child: Container(
                          key: _addressKey,
                          child: AppTextField(
                            label: 'Address',
                            controller: _addressController,
                            maxLines: 2,
                            maxLength: 160,
                            enabled: !state.submitting,
                            error: state.errors[RequestField.address],
                            onChanged: (value) =>
                                _controller(ref).setAddress(value),
                            textInputAction: TextInputAction.next,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppTokens.space4),
                      Focus(
                        focusNode: _areaFocus,
                        skipTraversal: true,
                        onFocusChange: (focused) {
                          if (!focused) _controller(ref).validateArea();
                        },
                        child: Column(
                          key: _areaKey,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            IgnorePointer(
                              ignoring: state.submitting,
                              child: AreaDropdown(
                                value: state.area,
                                onChanged: (value) =>
                                    _controller(ref).setArea(value),
                                label: 'Area',
                              ),
                            ),
                            if (state.errors[RequestField.area] != null) ...[
                              const SizedBox(height: AppTokens.space4),
                              Text(
                                state.errors[RequestField.area]!,
                                style: AppTypography.caption
                                    .copyWith(color: colors.rust),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: AppTokens.space8),
                      const LedgerRow(label: 'City', value: 'Islamabad'),
                    ],
                  ),
                ),
                const SizedBox(height: AppTokens.space16),
                _FormCard(
                  title: 'When',
                  child: Focus(
                    focusNode: _scheduleFocus,
                    skipTraversal: true,
                    onFocusChange: (focused) {
                      if (!focused) _controller(ref).validateSchedule();
                    },
                    child: Column(
                      key: _scheduleKey,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        IgnorePointer(
                          ignoring: state.submitting,
                          child: SlotPicker(
                            date: state.date,
                            slot: state.slot,
                            onChanged: (date, slot) =>
                                _controller(ref).setSchedule(date, slot),
                          ),
                        ),
                        if (state.errors[RequestField.date] != null) ...[
                          const SizedBox(height: AppTokens.space8),
                          Text(
                            state.errors[RequestField.date]!,
                            style: AppTypography.caption
                                .copyWith(color: colors.rust),
                          ),
                        ],
                        if (state.errors[RequestField.slot] != null) ...[
                          const SizedBox(height: AppTokens.space4),
                          Text(
                            state.errors[RequestField.slot]!,
                            style: AppTypography.caption
                                .copyWith(color: colors.rust),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppTokens.space16),
                _FormCard(
                  title: 'Materials',
                  child: Focus(
                    focusNode: _itemsFocus,
                    skipTraversal: true,
                    onFocusChange: (focused) {
                      if (!focused) _controller(ref).validateItems();
                    },
                    child: Column(
                      key: _itemsKey,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (state.items.isEmpty)
                          _EmptyMaterials(
                            onAdd: _openPicker,
                            onEstimate: () => context.push(AppRoutes.estimate),
                          )
                        else ...[
                          for (var i = 0; i < state.items.length; i++) ...[
                            if (i > 0) const PerforatedDivider(),
                            if (byId[state.items[i].materialId]
                                case final material?)
                              _RequestItemTile(
                                material: material,
                                grams: state.items[i].grams,
                                onGramsChanged: (grams) => _controller(ref)
                                    .setGrams(material.id, grams),
                                onRemove: () => _controller(ref)
                                    .removeMaterial(material.id),
                              ),
                          ],
                          const SizedBox(height: AppTokens.space12),
                          SecondaryButton(
                            label: 'Add material',
                            icon: Icons.add,
                            onPressed: _openPicker,
                          ),
                        ],
                        if (state.errors[RequestField.items] != null) ...[
                          const SizedBox(height: AppTokens.space8),
                          Text(
                            state.errors[RequestField.items]!,
                            style: AppTypography.caption
                                .copyWith(color: colors.rust),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppTokens.space16),
                _FormCard(
                  title: 'Notes',
                  child: AppTextField(
                    label: 'Notes (optional)',
                    controller: _notesController,
                    maxLines: 3,
                    maxLength: 300,
                    enabled: !state.submitting,
                    onChanged: (value) => _controller(ref).setNotes(value),
                  ),
                ),
              ],
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: colors.paperRaised,
            border: Border(top: BorderSide(color: colors.rule)),
          ),
          child: SafeArea(
            top: false,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * 0.65,
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppTokens.gutter,
                  AppTokens.space12,
                  AppTokens.gutter,
                  AppTokens.space12,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (failure != null) ...[
                      StatusBanner(
                        tone: BannerTone.error,
                        message: failure.message,
                        actionLabel: _failureActionLabel(failure),
                        onAction: switch (failure.code) {
                          'PRICE_MISSING' => _refreshRates,
                          'INVALID_DATE' ||
                          'INVALID_SLOT' ||
                          'INVALID_QUANTITY' ||
                          'AUTH_REQUIRED' =>
                            null,
                          _ when failure.isRetryable => _retrySubmit,
                          _ => null,
                        },
                      ),
                      const SizedBox(height: AppTokens.space12),
                    ],
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final stacked = constraints.maxWidth < 420 ||
                            MediaQuery.textScalerOf(context).scale(1) > 1.3;
                        final total = Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Estimated total',
                              style: AppTypography.caption
                                  .copyWith(color: colors.inkMuted),
                            ),
                            const SizedBox(height: 2),
                            Wrap(
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: AppTokens.space8,
                              children: [
                                MoneyText(
                                  paisa: estimatePaisa,
                                  style: MoneyStyle.hero,
                                ),
                                Text(
                                  '${state.items.length} '
                                  '${state.items.length == 1 ? 'material' : 'materials'} '
                                  '\\u00b7 ${Weight.formatGrams(totalGrams)}',
                                  style: AppTypography.caption
                                      .copyWith(color: colors.inkMuted),
                                ),
                              ],
                            ),
                          ],
                        );
                        if (stacked) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              total,
                              const SizedBox(height: AppTokens.space12),
                              PrimaryButton(
                                label: 'Confirm request',
                                loading: state.submitting,
                                onPressed: state.submitting ? null : _submit,
                              ),
                            ],
                          );
                        }
                        return Row(
                          children: [
                            Expanded(child: total),
                            const SizedBox(width: AppTokens.space12),
                            PrimaryButton(
                              label: 'Confirm request',
                              loading: state.submitting,
                              expand: false,
                              onPressed: state.submitting ? null : _submit,
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  String? _failureActionLabel(AppFailure failure) {
    if (failure.code == 'PRICE_MISSING') {
      return 'Refresh rates and try again';
    }
    if (failure.code == 'INVALID_DATE' ||
        failure.code == 'INVALID_SLOT' ||
        failure.code == 'INVALID_QUANTITY' ||
        failure.code == 'AUTH_REQUIRED') {
      return null;
    }
    return failure.isRetryable ? 'Try again' : null;
  }

  List<Widget> _savedAddressChips(WidgetRef ref) {
    final saved = ref.watch(savedAddressesProvider).valueOrNull ?? const [];
    if (saved.isEmpty) return const [];
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    return [
      Text(
        'Saved addresses',
        style: AppTypography.label.copyWith(color: colors.inkSoft),
      ),
      const SizedBox(height: AppTokens.space8),
      Wrap(
        spacing: AppTokens.space8,
        runSpacing: AppTokens.space8,
        children: [
          for (final address in saved)
            ActionChip(
              avatar: const Icon(Icons.bookmark_border, size: 18),
              label: Text(address.label),
              onPressed: () => _applySavedAddress(address),
              backgroundColor: colors.paper,
              side: BorderSide(color: colors.rule),
              tooltip: 'Use ${address.label}: ${address.addressLine}',
            ),
        ],
      ),
      const SizedBox(height: AppTokens.space16),
    ];
  }
}

class _FormCard extends StatelessWidget {
  const _FormCard({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title.toUpperCase(),
            style: AppTypography.label.copyWith(color: colors.moss),
          ),
          const SizedBox(height: AppTokens.space12),
          child,
        ],
      ),
    );
  }
}

class _EmptyMaterials extends StatelessWidget {
  const _EmptyMaterials({required this.onAdd, required this.onEstimate});

  final VoidCallback onAdd;
  final VoidCallback onEstimate;

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Add materials',
          style: AppTypography.title.copyWith(color: colors.ink),
        ),
        const SizedBox(height: AppTokens.space4),
        Text(
          'Pick the materials and weights for this pickup.',
          style: AppTypography.body.copyWith(color: colors.inkSoft),
        ),
        const SizedBox(height: AppTokens.space12),
        SecondaryButton(
          label: 'Add material',
          icon: Icons.add,
          onPressed: onAdd,
        ),
        const SizedBox(height: AppTokens.space8),
        SecondaryButton(
          label: 'Estimate value',
          onPressed: onEstimate,
        ),
      ],
    );
  }
}

class _RequestItemTile extends StatelessWidget {
  const _RequestItemTile({
    required this.material,
    required this.grams,
    required this.onGramsChanged,
    required this.onRemove,
  });

  final Material material;
  final int grams;
  final ValueChanged<int> onGramsChanged;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    final stacked = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    final lineTotal = Pricing.lineTotalPaisa(
      grams,
      material.pricePerKgPaisa,
    );
    final totalLabel = Text(
      'Line estimate',
      style: AppTypography.body.copyWith(color: colors.inkSoft),
    );
    final totalValue = MoneyText(paisa: lineTotal);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppTokens.space8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      material.name,
                      style: AppTypography.title.copyWith(color: colors.ink),
                    ),
                    const SizedBox(height: AppTokens.space4),
                    PriceTag(pricePerKgPaisa: material.pricePerKgPaisa),
                  ],
                ),
              ),
              IconButton(
                onPressed: onRemove,
                icon: const Icon(Icons.close),
                tooltip: 'Remove ${material.name}',
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                color: colors.inkSoft,
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space8),
          KgField(
            label: 'Weight',
            grams: grams,
            onChanged: onGramsChanged,
            showUnitToggle: true,
            presetsGrams: const [500, 1000, 5000, 10000],
          ),
          const SizedBox(height: AppTokens.space8),
          if (stacked) ...[
            totalLabel,
            const SizedBox(height: AppTokens.space4),
            totalValue,
          ] else
            Row(
              children: [
                Expanded(child: totalLabel),
                const SizedBox(width: AppTokens.space8),
                Flexible(child: totalValue),
              ],
            ),
        ],
      ),
    );
  }
}
