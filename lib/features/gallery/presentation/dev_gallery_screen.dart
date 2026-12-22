import 'package:flutter/material.dart';

import '../../../core/config/slots.dart';
import '../../../core/error/app_failure.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/enums.dart';
import '../../../domain/models/booking.dart';
import '../../../domain/models/booking_item.dart';
import '../../../domain/models/receipt.dart';

final _galleryBooking = Booking(
  id: 'gallery-booking',
  slipNo: 'SK-261206-0001',
  status: BookingStatus.weighed,
  addressLine: 'House 12, Street 4, G-11/3',
  area: 'G-11',
  city: 'Islamabad',
  pickupDate: DateTime(2026, 12, 6),
  slot: PickupSlot.morning,
  estimatedTotalPaisa: 115800,
  finalTotalPaisa: 115800,
  items: const [
    BookingItem(
      id: 'gallery-item',
      materialId: 'newspaper',
      materialName: 'Newspaper',
      materialCategory: 'paper',
      estimatedGrams: 9600,
      actualGrams: 9600,
      pricePerKgPaisa: 3000,
      lineTotalPaisa: 28800,
    ),
  ],
);

final _galleryReceipt = Receipt(
  receiptNo: 'SKR-261206-0001',
  bookingId: 'gallery-booking',
  amountPaisa: 115800,
  paidAt: DateTime(2026, 12, 6),
  method: 'cash',
);

class DevGalleryScreen extends StatefulWidget {
  const DevGalleryScreen({super.key});

  @override
  State<DevGalleryScreen> createState() => _DevGalleryScreenState();
}

class _DevGalleryScreenState extends State<DevGalleryScreen> {
  bool _dark = false;
  int _grams = 9600;
  String? _area = 'G-11';
  DateTime? _date = DateTime(2026, 12, 6);
  PickupSlot? _slot = Slots.all.first;
  int _segment = 0;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: _dark ? AppTheme.dark : AppTheme.light,
      child: Builder(
        builder: (context) {
          final colors = Theme.of(context).extension<KraftColors>()!;
          return PaperScaffold(
            appBar: AppBar(
              title: const Text('Design gallery'),
              actions: [
                IconButton(
                  tooltip: _dark ? 'Use light theme' : 'Use dark theme',
                  onPressed: () => setState(() => _dark = !_dark),
                  icon: Icon(
                    _dark ? Icons.light_mode : Icons.dark_mode,
                  ),
                ),
              ],
            ),
            child: ListView(
              children: [
                const SectionHeader(
                  kicker: 'PALETTE',
                  title: 'Kraft Ledger',
                ),
                const SizedBox(height: AppTokens.space12),
                Wrap(
                  spacing: AppTokens.space8,
                  runSpacing: AppTokens.space8,
                  children: [
                    for (final entry in <String, Color>{
                      'paper': colors.paper,
                      'paperRaised': colors.paperRaised,
                      'ink': colors.ink,
                      'inkSoft': colors.inkSoft,
                      'rule': colors.rule,
                      'moss': colors.moss,
                      'ochre': colors.ochre,
                      'kraft': colors.kraft,
                      'rust': colors.rust,
                      'teal': colors.teal,
                    }.entries)
                      _Swatch(name: entry.key, color: entry.value),
                  ],
                ),
                const SizedBox(height: AppTokens.space32),
                const SectionHeader(kicker: 'BRAND', title: 'Logo'),
                const SizedBox(height: AppTokens.space12),
                const Wrap(
                  spacing: AppTokens.space24,
                  runSpacing: AppTokens.space16,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    BrandMark.emblem(size: 56),
                    BrandMark.wordmark(size: 48),
                    BrandMark.hero(size: 120),
                  ],
                ),
                const SizedBox(height: AppTokens.space32),
                const SectionHeader(kicker: 'TYPE', title: 'Type scale'),
                const SizedBox(height: AppTokens.space12),
                _TypeRow(name: 'display', style: AppTypography.display),
                _TypeRow(name: 'h1', style: AppTypography.h1),
                _TypeRow(name: 'h2', style: AppTypography.h2),
                _TypeRow(name: 'title', style: AppTypography.title),
                _TypeRow(name: 'body', style: AppTypography.body),
                _TypeRow(name: 'bodyStrong', style: AppTypography.bodyStrong),
                _TypeRow(name: 'label', style: AppTypography.label),
                _TypeRow(name: 'caption', style: AppTypography.caption),
                _TypeRow(name: 'moneyXl', style: AppTypography.moneyXl),
                _TypeRow(name: 'money', style: AppTypography.money),
                const SizedBox(height: AppTokens.space32),
                const SectionHeader(kicker: 'CONTROLS', title: 'Buttons'),
                const SizedBox(height: AppTokens.space12),
                PrimaryButton(
                  label: 'Primary action',
                  icon: Icons.arrow_forward,
                  onPressed: () {},
                ),
                const SizedBox(height: AppTokens.space8),
                const PrimaryButton(
                    label: 'Loading', onPressed: null, loading: true),
                const SizedBox(height: AppTokens.space8),
                const PrimaryButton(label: 'Disabled', onPressed: null),
                const SizedBox(height: AppTokens.space8),
                SecondaryButton(
                  label: 'Secondary action',
                  icon: Icons.sell_outlined,
                  onPressed: () {},
                ),
                const SizedBox(height: AppTokens.space8),
                const SecondaryButton(
                  label: 'Danger action',
                  danger: true,
                  onPressed: null,
                ),
                const SizedBox(height: AppTokens.space16),
                SegmentedControl<int>(
                  semanticLabel: 'Sample segments',
                  value: _segment,
                  options: const [
                    (value: 0, label: 'Pending'),
                    (value: 1, label: 'Active'),
                    (value: 2, label: 'Suspended'),
                  ],
                  onChanged: (value) => setState(() => _segment = value),
                ),
                const SizedBox(height: AppTokens.space16),
                ActionGrid(
                  columns: 2,
                  children: [
                    ActionTile(
                      icon: Icons.local_shipping_outlined,
                      label: 'Request pickup',
                      primary: true,
                      onTap: () {},
                    ),
                    ActionTile(
                      icon: Icons.receipt_long_outlined,
                      label: 'My pickups',
                      badge: '2',
                      onTap: () {},
                    ),
                    ActionTile(
                      icon: Icons.sell_outlined,
                      label: 'Today’s rates',
                      onTap: () {},
                    ),
                    ActionTile(
                      icon: Icons.history,
                      label: 'Activity',
                      onTap: () {},
                    ),
                  ],
                ),
                const SizedBox(height: AppTokens.space32),
                const SectionHeader(kicker: 'INPUTS', title: 'Fields'),
                const SizedBox(height: AppTokens.space12),
                const AppTextField(
                    label: 'Full name', helper: 'Visible label above'),
                const SizedBox(height: AppTokens.space12),
                const AppTextField(
                  label: 'Phone',
                  helper: '03XX XXXXXXX',
                  error: 'Enter a valid Pakistani mobile number.',
                ),
                const SizedBox(height: AppTokens.space12),
                KgField(
                  label: 'Weight',
                  grams: _grams,
                  onChanged: (value) => setState(() => _grams = value),
                ),
                const SizedBox(height: AppTokens.space12),
                AreaDropdown(
                  value: _area,
                  onChanged: (value) => setState(() => _area = value),
                ),
                const SizedBox(height: AppTokens.space12),
                SlotPicker(
                  date: _date,
                  slot: _slot,
                  onChanged: (date, slot) => setState(() {
                    _date = date;
                    _slot = slot;
                  }),
                ),
                const SizedBox(height: AppTokens.space32),
                const SectionHeader(kicker: 'STATUS', title: 'Stamps'),
                const SizedBox(height: AppTokens.space12),
                Wrap(
                  spacing: AppTokens.space8,
                  runSpacing: AppTokens.space12,
                  children: [
                    for (final status in BookingStatus.values)
                      StampChip(status: status),
                  ],
                ),
                const SizedBox(height: AppTokens.space12),
                Wrap(
                  spacing: AppTokens.space8,
                  runSpacing: AppTokens.space12,
                  children: [
                    for (final status in AccountStatus.values)
                      StampChip.account(accountStatus: status, compact: true),
                  ],
                ),
                const SizedBox(height: AppTokens.space16),
                Wrap(
                  spacing: AppTokens.space12,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const ProfileAvatar(
                      initials: 'SK',
                      size: 32,
                      semanticLabel: 'Initials avatar, small',
                    ),
                    const ProfileAvatar(
                      initials: 'AK',
                      size: 48,
                      semanticLabel: 'Initials avatar, medium',
                    ),
                    ProfileAvatar(
                      initials: initialsFor('Sajidullah Khan'),
                      size: 72,
                      showCameraBadge: true,
                      onTap: () {},
                      semanticLabel: 'Editable avatar',
                    ),
                    const ProfileAvatar(
                      initials: 'UP',
                      size: 48,
                      uploading: true,
                      semanticLabel: 'Avatar uploading',
                    ),
                  ],
                ),
                const SizedBox(height: AppTokens.space16),
                const StatusBanner(
                  tone: BannerTone.info,
                  title: 'Rates updated',
                  message: 'Reference prices were refreshed this morning.',
                ),
                const SizedBox(height: AppTokens.space8),
                const StatusBanner(
                  tone: BannerTone.success,
                  message: 'Weights confirmed. Receipt ready.',
                ),
                const SizedBox(height: AppTokens.space8),
                const StatusBanner(
                  tone: BannerTone.warning,
                  message: 'Batteries are hazardous: keep them intact.',
                ),
                const SizedBox(height: AppTokens.space8),
                StatusBanner(
                  tone: BannerTone.error,
                  message: 'Could not load today’s rates.',
                  actionLabel: 'Retry',
                  onAction: () {},
                ),
                const SizedBox(height: AppTokens.space32),
                const SectionHeader(
                    kicker: 'LEDGER', title: 'Slips and receipt'),
                const SizedBox(height: AppTokens.space12),
                WeighSlipCard(
                  slipNo: _galleryBooking.slipNo,
                  footer: const Text('Bring this slip to the pickup.'),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: AppTokens.space8,
                        children: [
                          StampChip(
                              status: _galleryBooking.status, compact: true),
                          PriceTag(
                            pricePerKgPaisa:
                                _galleryBooking.items.first.pricePerKgPaisa,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppTokens.space8),
                      const MoneyText(paisa: 115800, style: MoneyStyle.hero),
                      const PerforatedDivider(),
                      const LedgerRow(label: 'Estimated', value: 'Rs 1,158'),
                      const LedgerRow(
                        label: 'Final',
                        value: 'Rs 1,158',
                        strong: true,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppTokens.space16),
                BookingTimeline(booking: _galleryBooking),
                const SizedBox(height: AppTokens.space16),
                ReceiptCard(receipt: _galleryReceipt, booking: _galleryBooking),
                const SizedBox(height: AppTokens.space32),
                const SectionHeader(
                    kicker: 'STATES', title: 'Empty, error, loading'),
                const SizedBox(height: AppTokens.space12),
                const EmptyState(
                  icon: Icons.receipt_long_outlined,
                  title: 'No pickups yet',
                  message: 'Estimate your scrap to book the first pickup.',
                ),
                const SizedBox(height: AppTokens.space16),
                ErrorState(
                  failure: const AppFailure(
                    code: 'NETWORK',
                    message:
                        "Can't reach SmartKabari. Check your internet and retry.",
                    isRetryable: true,
                  ),
                  onRetry: () {},
                ),
                const SizedBox(height: AppTokens.space16),
                const LoadingBlock(lines: 3),
                const SizedBox(height: AppTokens.space16),
                const InfoNote(
                  text: 'Final amount is calculated after weighing.',
                ),
                const SizedBox(height: AppTokens.space32),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({required this.name, required this.color});
  final String name;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        width: 96,
        padding: const EdgeInsets.all(AppTokens.space8),
        decoration: BoxDecoration(
          color: color,
          border: Border.all(color: AppColors.ink),
          borderRadius: BorderRadius.circular(AppTokens.radiusXs),
        ),
        child: Text(
          name,
          style: AppTypography.caption.copyWith(
            color: color.computeLuminance() > 0.4
                ? AppColors.ink
                : AppColors.paperText,
          ),
        ),
      );
}

class _TypeRow extends StatelessWidget {
  const _TypeRow({required this.name, required this.style});
  final String name;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<KraftColors>()!;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppTokens.space8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 84,
            child: Text(
              name,
              style: AppTypography.caption.copyWith(color: colors.inkMuted),
            ),
          ),
          Expanded(
            child: Text(
              'Rs 1,158 · 9.6 kg',
              style: style.copyWith(color: colors.ink),
            ),
          ),
        ],
      ),
    );
  }
}
