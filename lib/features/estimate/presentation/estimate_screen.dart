import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/error/app_failure.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/inputs/booking_item_input.dart';
import '../application/estimate_controller.dart';
import 'widgets/estimate_line_tile.dart';
import 'widgets/material_picker_sheet.dart';

class EstimateScreen extends ConsumerStatefulWidget {
  const EstimateScreen({super.key, this.initialItems});
  final List<BookingItemInput>? initialItems;

  @override
  ConsumerState<EstimateScreen> createState() => _EstimateScreenState();
}

class _EstimateScreenState extends ConsumerState<EstimateScreen> {
  EstimateController get _notifier => ref.read(
        estimateControllerProvider(widget.initialItems).notifier,
      );

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.customerHome);
    }
  }

  Future<void> _openPicker() async {
    final current =
        ref.read(estimateControllerProvider(widget.initialItems)).valueOrNull;
    if (current == null) return;
    if (current.lines.length >= EstimateState.maxLines) {
      showAppSnack(context, 'You can add up to 8 materials.');
      return;
    }
    final picked = await showMaterialPickerSheet(
      context,
      materials: current.materials,
      selectedIds: current.lines.map((line) => line.material.id).toSet(),
    );
    if (picked == null || !mounted) return;
    final added = _notifier.addMaterial(picked);
    if (!added && mounted) {
      showAppSnack(context, 'You can add up to 8 materials.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = estimateControllerProvider(widget.initialItems);
    final estimate = ref.watch(provider);

    return PaperScaffold(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(
            kicker: 'ESTIMATE',
            title: "What's it worth?",
            onBack: _back,
            bottomGap: AppTokens.space16,
          ),
          Expanded(
            child: estimate.when(
              loading: () => const LoadingBlock(lines: 6),
              error: (error, _) => ErrorState(
                failure: error is AppFailure
                    ? error
                    : const AppFailure(
                        code: 'ESTIMATE',
                        message: 'We could not load the materials.',
                        isRetryable: true,
                      ),
                onRetry: () => ref.invalidate(provider),
              ),
              data: (state) => Column(
                children: [
                  Expanded(
                    child: state.isEmpty
                        ? Column(
                            children: [
                              const Expanded(
                                child: EmptyState(
                                  icon: Icons.playlist_add,
                                  title: 'Build your estimate',
                                  message:
                                      'Add the materials you want to sell.',
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppTokens.space24,
                                ),
                                child: PrimaryButton(
                                  label: 'Add material',
                                  icon: Icons.add,
                                  onPressed: _openPicker,
                                ),
                              ),
                              const SizedBox(height: AppTokens.space12),
                            ],
                          )
                        : SingleChildScrollView(
                            padding: const EdgeInsets.only(
                              bottom: AppTokens.space16,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                for (final line in state.lines)
                                  Padding(
                                    padding: const EdgeInsets.only(
                                      bottom: AppTokens.space12,
                                    ),
                                    child: EstimateLineTile(
                                      line: line,
                                      onGramsChanged: (grams) =>
                                          _notifier.setGrams(
                                        line.material.id,
                                        grams,
                                      ),
                                      onRemove: () => _notifier
                                          .removeLine(line.material.id),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                  ),
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: MediaQuery.sizeOf(context).height * 0.65,
                    ),
                    child: SingleChildScrollView(
                      child: _EstimateFooter(
                        state: state,
                        onAdd: _openPicker,
                        onContinue: state.canContinue
                            ? () => context.push(
                                  AppRoutes.request,
                                  extra: state.items,
                                )
                            : null,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EstimateFooter extends StatelessWidget {
  const _EstimateFooter({
    required this.state,
    required this.onContinue,
    required this.onAdd,
  });

  final EstimateState state;
  final VoidCallback? onContinue;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PerforatedDivider(),
        const SizedBox(height: AppTokens.space12),
        Text(
          'Estimated total',
          style: AppTypography.label.copyWith(color: colors.inkMuted),
        ),
        const SizedBox(height: AppTokens.space4),
        MoneyText(paisa: state.totalPaisa, style: MoneyStyle.hero),
        const SizedBox(height: AppTokens.space4),
        Text(
          'Final amount is set after weighing',
          style: AppTypography.caption.copyWith(color: colors.inkMuted),
        ),
        const SizedBox(height: AppTokens.space12),
        const InfoNote(
          text:
              'Estimate only — the final amount is calculated by the server after weighing and cannot be paid out from this screen.',
        ),
        const SizedBox(height: AppTokens.space12),
        if (state.lines.isNotEmpty) ...[
          SecondaryButton(
            label: 'Add material',
            icon: Icons.add,
            onPressed: onAdd,
          ),
          const SizedBox(height: AppTokens.space8),
        ],
        PrimaryButton(
          label: 'Continue to request',
          onPressed: onContinue,
        ),
      ],
    );
  }
}
