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

class _Faq {
  const _Faq(this.question, this.answer);
  final String question;
  final String answer;
}

const _customerFaqs = [
  _Faq(
    'How are prices decided?',
    'Each material has a reference rate per kg set by SmartKabari. The '
        'reference rate is shown before you book and is locked on your booking '
        'slip.',
  ),
  _Faq(
    'Is the estimate the final amount?',
    'No. The estimate is based on the weights you enter. The final amount is '
        'calculated by the server from the actual weights recorded at pickup.',
  ),
  _Faq(
    'When do I pay?',
    'You pay in cash when the kabariwala hands over the processed scrap. '
        'After checking the final amount and who receives it, tap confirm to '
        'close the pickup and unlock the receipt.',
  ),
  _Faq(
    'Can I cancel a pickup?',
    'Yes, while it is still waiting for a kabariwala or after one is assigned, '
        'as long as weighing has not started. Open the pickup and choose '
        'Cancel pickup.',
  ),
  _Faq(
    'What if the weights look wrong?',
    'Do not confirm. Use Report an issue on the pickup screen and our team '
        'will review the recorded weights with you.',
  ),
  _Faq(
    'Where can I find my receipts?',
    'Every completed pickup keeps a receipt. Open Pickups, choose Completed '
        'and tap View receipt; you can copy or share it as text.',
  ),
];

const _collectorFaqs = [
  _Faq(
    'Who can see open pickups?',
    'Approved kabariwalas see the area, date, weight and estimated value of '
        'each open request. Customer names, phone numbers and exact addresses '
        'are hidden until you accept.',
  ),
  _Faq(
    'What happens after I accept?',
    'The pickup is assigned to you and the full address, customer contact and '
        'next step appear. It moves to your Active tab.',
  ),
  _Faq(
    'How do I record weights?',
    'Open the active pickup, start the trip, then enter the actual weight for '
        'every material. Enter 0 for any material the customer did not hand '
        'over. The final total is calculated by the server.',
  ),
  _Faq(
    'When do I get paid?',
    'Cash is handed over at pickup. Earnings appear in your ledger after the '
        'customer confirms the cash payment.',
  ),
  _Faq(
    'Why is my account pending?',
    'New kabariwala accounts need email verification and an admin review. '
        'You can keep the app open on the review screen; it updates '
        'automatically once approved.',
  ),
];

/// Help, FAQ and quick links. Role-aware so customers and kabariwalas see the
/// questions that apply to them.
class HelpScreen extends ConsumerWidget {
  const HelpScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    final role = ref.watch(currentProfileProvider).valueOrNull?.role;
    final faqs = role == UserRole.collector ? _collectorFaqs : _customerFaqs;
    final signedIn = role != null;
    final canGoBack = Navigator.of(context).canPop();

    return PaperScaffold(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(
            kicker: 'HELP',
            title: 'Help & FAQ',
            onBack: canGoBack ? () => Navigator.of(context).maybePop() : null,
            bottomGap: AppTokens.space16,
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(bottom: AppTokens.space32),
              children: [
                const SectionHeader(kicker: 'GUIDE', title: 'Common questions'),
                const SizedBox(height: AppTokens.space12),
                if (role != null) ...[
                  InfoNote(
                    text: role == UserRole.collector
                        ? 'Showing answers for kabariwalas.'
                        : 'Showing answers for customers.',
                  ),
                  const SizedBox(height: AppTokens.space12),
                ],
                AppCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTokens.space12,
                    vertical: AppTokens.space4,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < faqs.length; i++) ...[
                        if (i > 0) const PerforatedDivider(),
                        Theme(
                          data: Theme.of(context).copyWith(
                            dividerColor: Colors.transparent,
                          ),
                          child: ExpansionTile(
                            tilePadding: const EdgeInsets.symmetric(
                              horizontal: AppTokens.space4,
                            ),
                            childrenPadding: const EdgeInsets.fromLTRB(
                              AppTokens.space4,
                              0,
                              AppTokens.space4,
                              AppTokens.space12,
                            ),
                            expandedCrossAxisAlignment:
                                CrossAxisAlignment.start,
                            title: Text(
                              faqs[i].question,
                              style: AppTypography.bodyStrong
                                  .copyWith(color: colors.ink),
                            ),
                            children: [
                              Text(
                                faqs[i].answer,
                                style: AppTypography.body
                                    .copyWith(color: colors.inkSoft),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppTokens.space24),
                const SectionHeader(
                  kicker: 'STILL STUCK?',
                  title: 'Contact support',
                ),
                const SizedBox(height: AppTokens.space12),
                const InfoNote(
                  icon: Icons.support_agent_outlined,
                  text:
                      'Send us a message from the app and we will reply in your '
                      'Activity feed. Include your slip number for pickup issues.',
                ),
                const SizedBox(height: AppTokens.space12),
                if (signedIn)
                  PrimaryButton(
                    label: 'Contact support',
                    icon: Icons.support_agent_outlined,
                    onPressed: () => context.push(AppRoutes.support),
                  )
                else
                  const InfoNote(
                    icon: Icons.lock_outline,
                    text: 'Sign in to contact support and track your requests.',
                  ),
                const SizedBox(height: AppTokens.space24),
                AppCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTokens.space12,
                    vertical: AppTokens.space4,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _LinkRow(
                        icon: Icons.privacy_tip_outlined,
                        label: 'Privacy policy',
                        onTap: () => context.push(AppRoutes.privacy),
                      ),
                      const PerforatedDivider(),
                      _LinkRow(
                        icon: Icons.description_outlined,
                        label: 'Terms of use',
                        onTap: () => context.push(AppRoutes.terms),
                      ),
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

class _LinkRow extends StatelessWidget {
  const _LinkRow({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppTokens.space8),
            child: Row(
              children: [
                Icon(icon, size: 20, color: colors.moss),
                const SizedBox(width: AppTokens.space12),
                Expanded(
                  child: Text(
                    label,
                    style: AppTypography.bodyStrong.copyWith(color: colors.ink),
                  ),
                ),
                Icon(Icons.chevron_right, size: 22, color: colors.inkSoft),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

enum LegalKind { privacy, terms }

/// Plain-language privacy policy and terms summary accessible before and
/// after sign-in.
class LegalScreen extends StatelessWidget {
  const LegalScreen({super.key, required this.kind});
  final LegalKind kind;

  List<(String, String)> get _sections => kind == LegalKind.privacy
      ? const [
          (
            'What we collect',
            'Your name, mobile number, email address, area and city; pickup '
                'addresses you enter or save; pickup details and weights; '
                'support messages; and the dates you accept these terms.'
          ),
          (
            'How we use it',
            'To match your pickup with a kabariwala, share contact details '
                'with the assigned kabariwala only after acceptance, calculate '
                'server-side totals and receipts, and send in-app updates '
                'about your pickups and account.'
          ),
          (
            'Who can see it',
            'You can read only your own records. Other customers cannot see '
                'them. Kabariwalas see open pickups without your identity or '
                'address, and see your first name, phone and address only '
                'after accepting your pickup. Database access rules are '
                'enforced on the server.'
          ),
          (
            'Storage and security',
            'Data is stored in SmartKabari\u2019s hosted database with '
                'row-level security. Writes go through server-side functions; '
                'the app never stores your password or sends money totals.'
          ),
          (
            'Your choices',
            'You can edit your profile, delete saved addresses and notification '
                'preferences, or request account deletion from Help & support. '
                'We may keep pickup and payment records where needed for '
                'accounting and dispute resolution.'
          ),
          (
            'Contact',
            'For privacy questions or data requests, send a message through '
                'Help & support inside the app.'
          ),
        ]
      : const [
          (
            'Using SmartKabari',
            'SmartKabari helps customers request scrap pickups and helps '
                'approved kabariwalas find and collect them. You must provide '
                'accurate details and use one account for yourself.'
          ),
          (
            'Rates and estimates',
            'Reference rates per kg are shown in the app. Estimates based on '
                'customer-entered weights are not a final offer. Final amounts '
                'are calculated by the server from actual weights recorded at '
                'pickup.'
          ),
          (
            'Cash payment',
            'Payment is made in cash at pickup. The customer confirms the '
                'final amount shown on screen before the pickup is completed '
                'and the receipt is issued.'
          ),
          (
            'Kabariwala accounts',
            'Kabariwala accounts need a verified email and admin approval '
                'before accepting pickups. Accounts may be suspended or '
                'rejected for misuse. Do not share customer details outside '
                'the pickup.'
          ),
          (
            'Cancellations and issues',
            'Pickups can be cancelled before weighing starts. If something '
                'goes wrong, report it from the pickup screen or contact '
                'support. Repeated misuse may lead to account limits.'
          ),
          (
            'Changes',
            'We may update these terms as the service evolves. Continuing to '
                'use the app after an update means you accept the updated '
                'terms.'
          ),
        ];

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    final title = kind == LegalKind.privacy ? 'Privacy policy' : 'Terms of use';
    final canGoBack = Navigator.of(context).canPop();
    return PaperScaffold(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(
            kicker: 'LEGAL',
            title: title,
            onBack: canGoBack ? () => Navigator.of(context).maybePop() : null,
            bottomGap: AppTokens.space16,
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(bottom: AppTokens.space32),
              children: [
                Text(
                  kind == LegalKind.privacy
                      ? 'Your scrap, your data, handled plainly.'
                      : 'Simple rules for honest pickups.',
                  style: AppTypography.title.copyWith(color: colors.ink),
                ),
                const SizedBox(height: AppTokens.space8),
                Text(
                  'Summary of the key points. Wording may be updated as features '
                  'change.',
                  style: AppTypography.caption.copyWith(color: colors.inkMuted),
                ),
                for (final (heading, body) in _sections) ...[
                  const SizedBox(height: AppTokens.space20),
                  Text(
                    heading,
                    style: AppTypography.h2.copyWith(color: colors.ink),
                  ),
                  const SizedBox(height: AppTokens.space8),
                  Text(
                    body,
                    style: AppTypography.body.copyWith(
                      color: colors.inkSoft,
                      fontSize: 15,
                      height: 1.5,
                    ),
                  ),
                ],
                const SizedBox(height: AppTokens.space24),
                const PerforatedDivider(),
                const SizedBox(height: AppTokens.space16),
                SecondaryButton(
                  label: 'Go to help & support',
                  onPressed: () => context.pushReplacement(AppRoutes.help),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
