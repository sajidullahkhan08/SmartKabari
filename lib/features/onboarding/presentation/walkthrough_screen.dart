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

class _Step {
  const _Step(this.icon, this.title, this.body);
  final IconData icon;
  final String title;
  final String body;
}

const _customerSteps = [
  _Step(
    Icons.sell_outlined,
    'See today\u2019s rates',
    'Every material has a transparent per-kg reference rate, so you know '
        'what your scrap is worth before anyone arrives.',
  ),
  _Step(
    Icons.edit_calendar_outlined,
    'Book a 3-hour window',
    'Estimate the weights, pick an address and a date within the next 14 days, '
        'then choose a pickup slot: 9 am\u201312 pm, 12\u20133 pm or '
        '3\u20136 pm. You can change the items right up to submission.',
  ),
  _Step(
    Icons.scale_outlined,
    'Weighed honestly',
    'Your kabariwala records the actual weight of every material on a digital '
        'slip. Totals are calculated by the server, never typed by hand.',
  ),
  _Step(
    Icons.payments_outlined,
    'Confirm & get paid in cash',
    'Check the final amount, confirm the cash payment, and keep the receipt '
        'in your pickup ledger.',
  ),
];

const _collectorSteps = [
  _Step(
    Icons.work_outline,
    'Find open pickups nearby',
    'Open jobs show the area, date, weight and estimated value. Customer '
        'names, phone numbers and addresses stay private until you accept.',
  ),
  _Step(
    Icons.handshake_outlined,
    'Accept in one tap',
    'First come, first served. Once you accept, the full address, customer '
        'contact and the next step appear on your job.',
  ),
  _Step(
    Icons.scale_outlined,
    'Record actual weights',
    'Start the trip, enter a real weight for every material (0 if not handed '
        'over) and submit. The final total comes back from the server.',
  ),
  _Step(
    Icons.account_balance_wallet_outlined,
    'Get confirmed & track earnings',
    'When the customer confirms the cash payment, the pickup closes and the '
        'amount lands in your earnings ledger.',
  ),
];

/// First-run "How SmartKabari works" walkthrough. Signed-in users are sent
/// here once per role by the router; signed-out visitors can preview it from
/// the welcome screen.
class WalkthroughScreen extends ConsumerStatefulWidget {
  const WalkthroughScreen({super.key, this.role});

  /// `customer` or `collector`. Defaults to customer.
  final String? role;

  @override
  ConsumerState<WalkthroughScreen> createState() => _WalkthroughScreenState();
}

class _WalkthroughScreenState extends ConsumerState<WalkthroughScreen> {
  final _pageController = PageController();
  int _index = 0;

  UserRole get _role =>
      widget.role == 'collector' ? UserRole.collector : UserRole.customer;

  List<_Step> get _steps =>
      _role == UserRole.collector ? _collectorSteps : _customerSteps;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    var profile = ref.read(authControllerProvider).valueOrNull;
    if (profile == null) {
      // The stored session may still be restoring when Skip is tapped.
      try {
        profile = await ref.read(authControllerProvider.future);
      } catch (_) {
        profile = ref.read(authControllerProvider).valueOrNull;
      }
      if (!mounted) return;
    }
    if (profile == null) {
      await ref.read(settingsControllerProvider.notifier).markWelcomeSeen();
      if (!mounted) return;
      context.go('${AppRoutes.signup}?role=${_role.name}');
      return;
    }
    await ref.read(settingsControllerProvider.notifier).markWalkthroughSeen(
          isCollector: profile.role == UserRole.collector,
        );
    if (!mounted) return;
    context.go(profile.homeRoute);
  }

  void _next() {
    final steps = _steps;
    if (_index >= steps.length - 1) {
      _finish();
      return;
    }
    AppHaptics.tap();
    _pageController.nextPage(
      duration: motionDuration(context, const Duration(milliseconds: 260)),
      curve: AppTokens.curveEnter,
    );
  }

  void _back() {
    if (_index <= 0) return;
    AppHaptics.tap();
    _pageController.previousPage(
      duration: motionDuration(context, const Duration(milliseconds: 260)),
      curve: AppTokens.curveEnter,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    final steps = _steps;
    final isLast = _index == steps.length - 1;

    return PaperScaffold(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: AppTokens.space8),
          Row(
            children: [
              Expanded(
                child: Text(
                  _role == UserRole.collector
                      ? 'HOW IT WORKS \u00b7 KABARIWALA'
                      : 'HOW IT WORKS \u00b7 CUSTOMER',
                  style: AppTypography.label.copyWith(color: colors.moss),
                ),
              ),
              TextButton(
                onPressed: _finish,
                style: TextButton.styleFrom(
                  foregroundColor: colors.inkSoft,
                  minimumSize: const Size(48, 48),
                ),
                child: const Text('Skip'),
              ),
            ],
          ),
          Expanded(
            child: PageView.builder(
              controller: _pageController,
              itemCount: steps.length,
              onPageChanged: (index) => setState(() => _index = index),
              itemBuilder: (context, index) => _StepSlide(
                step: steps[index],
                number: index + 1,
              ),
            ),
          ),
          const SizedBox(height: AppTokens.space12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < steps.length; i++)
                Semantics(
                  label: 'Step ${i + 1} of ${steps.length}',
                  selected: i == _index,
                  child: AnimatedContainer(
                    duration: motionDuration(
                      context,
                      AppTokens.durationFast,
                    ),
                    margin: const EdgeInsets.symmetric(
                      horizontal: AppTokens.space4,
                    ),
                    height: 8,
                    width: i == _index ? 24 : 8,
                    decoration: BoxDecoration(
                      color: i == _index ? colors.lime : colors.rule,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppTokens.space20),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_index > 0) ...[
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _back,
                      child: const Text('Back'),
                    ),
                  ),
                  const SizedBox(width: AppTokens.space12),
                ],
                Expanded(
                  flex: _index > 0 ? 2 : 1,
                  child: PrimaryButton(
                    label: isLast ? 'Get started' : 'Next',
                    expand: true,
                    onPressed: _next,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppTokens.space12),
        ],
      ),
    );
  }
}

class _StepSlide extends StatelessWidget {
  const _StepSlide({required this.step, required this.number});

  final _Step step;

  /// 1-based step number, kept for semantics/debugging.
  final int number;

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    return Center(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 96,
              height: 96,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: colors.mossSoft,
                shape: BoxShape.circle,
              ),
              child: Icon(
                step.icon,
                size: 40,
                color: colors.moss,
              ),
            ),
            const SizedBox(height: AppTokens.space24),
            Text(
              step.title,
              textAlign: TextAlign.center,
              style: AppTypography.h1.copyWith(color: colors.ink),
            ),
            const SizedBox(height: AppTokens.space12),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Text(
                step.body,
                textAlign: TextAlign.center,
                style: AppTypography.body.copyWith(color: colors.inkSoft),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
