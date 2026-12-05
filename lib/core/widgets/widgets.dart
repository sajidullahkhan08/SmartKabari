import 'package:flutter/material.dart';
import '../config/areas.dart';
import '../config/slots.dart';
import '../error/app_failure.dart';
import '../formatting/money.dart';
import '../formatting/weight.dart';
import '../../domain/enums.dart';
import '../../domain/models/booking.dart';
import '../../domain/models/receipt.dart';

enum MoneyStyle { hero, body, mono }

class LedgerTabItem {
  const LedgerTabItem({required this.label, required this.icon});
  final String label;
  final IconData icon;
}

class PaperScaffold extends StatelessWidget {
  const PaperScaffold(
      {super.key,
      required this.child,
      this.appBar,
      this.bottomBar,
      this.padding = const EdgeInsets.all(16)});
  final Widget child;
  final PreferredSizeWidget? appBar;
  final Widget? bottomBar;
  final EdgeInsets padding;
  @override
  Widget build(BuildContext c) => Scaffold(
      appBar: appBar,
      bottomNavigationBar: bottomBar,
      body: SafeArea(child: Padding(padding: padding, child: child)));
}

class SectionHeader extends StatelessWidget {
  const SectionHeader(
      {super.key,
      required this.kicker,
      required this.title,
      this.actionLabel,
      this.onAction});
  final String kicker, title;
  final String? actionLabel;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext c) => Row(children: [
        Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
              Text(kicker),
              Text(title, style: Theme.of(c).textTheme.titleLarge)
            ])),
        if (actionLabel != null)
          TextButton(onPressed: onAction, child: Text(actionLabel!))
      ]);
}

class LedgerTabBar extends StatelessWidget {
  const LedgerTabBar(
      {super.key,
      required this.items,
      required this.index,
      required this.onTap});
  final List<LedgerTabItem> items;
  final int index;
  final ValueChanged<int> onTap;
  @override
  Widget build(BuildContext c) => NavigationBar(
          selectedIndex: index,
          onDestinationSelected: onTap,
          destinations: [
            for (final x in items)
              NavigationDestination(icon: Icon(x.icon), label: x.label)
          ]);
}

class PrimaryButton extends StatelessWidget {
  const PrimaryButton(
      {super.key,
      required this.label,
      required this.onPressed,
      this.loading = false,
      this.icon,
      this.expand = true});
  final String label;
  final VoidCallback? onPressed;
  final bool loading, expand;
  final IconData? icon;
  @override
  Widget build(BuildContext c) {
    final b = ElevatedButton(
        onPressed: loading ? null : onPressed,
        child: Text(loading ? 'Loading…' : label));
    return expand
        ? SizedBox(height: 48, width: double.infinity, child: b)
        : SizedBox(height: 48, child: b);
  }
}

class SecondaryButton extends StatelessWidget {
  const SecondaryButton(
      {super.key,
      required this.label,
      this.onPressed,
      this.icon,
      this.danger = false});
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool danger;
  @override
  Widget build(BuildContext c) =>
      OutlinedButton(onPressed: onPressed, child: Text(label));
}

class AppTextField extends StatelessWidget {
  const AppTextField(
      {super.key,
      required this.label,
      this.controller,
      this.helper,
      this.error,
      this.keyboardType,
      this.maxLength,
      this.maxLines = 1,
      this.onChanged,
      this.enabled = true,
      this.obscureText = false});
  final String label;
  final TextEditingController? controller;
  final String? helper, error;
  final TextInputType? keyboardType;
  final int? maxLength;
  final int maxLines;
  final ValueChanged<String>? onChanged;
  final bool enabled, obscureText;
  @override
  Widget build(BuildContext c) => TextField(
      controller: controller,
      enabled: enabled,
      obscureText: obscureText,
      onChanged: onChanged,
      keyboardType: keyboardType,
      maxLength: maxLength,
      maxLines: maxLines,
      decoration: InputDecoration(
          labelText: label, helperText: helper, errorText: error));
}

class KgField extends StatelessWidget {
  const KgField(
      {super.key,
      required this.label,
      required this.grams,
      required this.onChanged,
      this.minGrams = 100,
      this.maxGrams = 500000});
  final String label;
  final int grams, minGrams, maxGrams;
  final ValueChanged<int> onChanged;
  @override
  Widget build(BuildContext c) => AppTextField(
      label: label,
      onChanged: (v) {
        final g = Weight.parseKg(v);
        if (g != null && g >= minGrams && g <= maxGrams) onChanged(g);
      });
}

class MoneyText extends StatelessWidget {
  const MoneyText(
      {super.key,
      required this.paisa,
      this.style = MoneyStyle.body,
      this.color});
  final int paisa;
  final MoneyStyle style;
  final Color? color;
  @override
  Widget build(BuildContext c) =>
      Text(Money.format(paisa), style: TextStyle(color: color));
}

class StampChip extends StatelessWidget {
  const StampChip({super.key, required this.status, this.compact = false});
  final BookingStatus status;
  final bool compact;
  @override
  Widget build(BuildContext c) => Chip(label: Text(status.label));
}

class WeighSlipCard extends StatelessWidget {
  const WeighSlipCard(
      {super.key, required this.slipNo, required this.child, this.footer});
  final String slipNo;
  final Widget child;
  final Widget? footer;
  @override
  Widget build(BuildContext c) => Card(
      child:
          Column(children: [Text(slipNo), child, if (footer != null) footer!]));
}

class ReceiptCard extends StatelessWidget {
  const ReceiptCard({super.key, required this.receipt, required this.booking});
  final Receipt receipt;
  final Booking booking;
  @override
  Widget build(BuildContext c) => WeighSlipCard(
      slipNo: booking.slipNo, child: MoneyText(paisa: receipt.amountPaisa));
}

class PerforatedDivider extends StatelessWidget {
  const PerforatedDivider({super.key, this.dash = 4, this.gap = 4});
  final double dash, gap;
  @override
  Widget build(BuildContext c) => const Divider();
}

class LedgerRow extends StatelessWidget {
  const LedgerRow(
      {super.key,
      required this.label,
      required this.value,
      this.leading,
      this.strong = false});
  final String label, value;
  final Widget? leading;
  final bool strong;
  @override
  Widget build(BuildContext c) =>
      ListTile(leading: leading, title: Text(label), trailing: Text(value));
}

class BookingTimeline extends StatelessWidget {
  const BookingTimeline({super.key, required this.booking});
  final Booking booking;
  @override
  Widget build(BuildContext c) => Text(booking.status.label);
}

class EmptyState extends StatelessWidget {
  const EmptyState(
      {super.key,
    this.icon = Icons.inbox_outlined,
      required this.title,
      required this.message,
      this.actionLabel,
      this.onAction});
  final IconData icon;
  final String title, message;
  final String? actionLabel;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext c) => Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon),
        Text(title),
        Text(message),
        if (actionLabel != null)
          TextButton(onPressed: onAction, child: Text(actionLabel!))
      ]));
}

class ErrorState extends StatelessWidget {
  const ErrorState({super.key, required this.failure, required this.onRetry});
  final AppFailure failure;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext c) => EmptyState(
      icon: Icons.error,
      title: 'Could not load this',
      message: failure.message,
      actionLabel: 'Try again',
      onAction: onRetry);
}

class LoadingBlock extends StatelessWidget {
  const LoadingBlock({super.key, this.lines = 3});
  final int lines;
  @override
  Widget build(BuildContext c) =>
      const Center(child: CircularProgressIndicator());
}

class AreaDropdown extends StatelessWidget {
  const AreaDropdown(
      {super.key,
      required this.value,
      required this.onChanged,
      this.label = 'Area'});
  final String? value;
  final ValueChanged<String?> onChanged;
  final String label;
  @override
  Widget build(BuildContext c) => DropdownButtonFormField<String>(
      value: value,
      items: [
        for (final a in Areas.all) DropdownMenuItem(value: a, child: Text(a))
      ],
      onChanged: onChanged);
}

class SlotPicker extends StatelessWidget {
  const SlotPicker(
      {super.key,
      required this.date,
      required this.slot,
      required this.onChanged});
  final DateTime? date;
  final PickupSlot? slot;
  final void Function(DateTime, PickupSlot) onChanged;
  @override
  Widget build(BuildContext c) => Wrap(children: [
        for (final s in Slots.all)
          ChoiceChip(
              label: Text(s.label),
              selected: s == slot,
              onSelected: (v) {
                if (v) onChanged(date ?? DateTime.now(), s);
              })
      ]);
}

class PriceTag extends StatelessWidget {
  const PriceTag({super.key, required this.pricePerKgPaisa});
  final int pricePerKgPaisa;
  @override
  Widget build(BuildContext c) => Text('${Money.format(pricePerKgPaisa)}/kg');
}

class InfoNote extends StatelessWidget {
  const InfoNote(
      {super.key, required this.text, this.icon = Icons.info_outline});
  final String text;
  final IconData icon;
  @override
  Widget build(BuildContext c) =>
      ListTile(leading: Icon(icon), title: Text(text));
}

void showAppSnack(BuildContext c, String m, {bool isError = false}) =>
    ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(m)));
Future<bool> showConfirmDialog(BuildContext c,
        {required String title,
        required String message,
        required String confirmLabel,
        bool danger = false}) async =>
    (await showDialog<bool>(
        context: c,
        builder: (x) =>
            AlertDialog(title: Text(title), content: Text(message), actions: [
              TextButton(
                  onPressed: () => Navigator.pop(x, false),
                  child: const Text('Cancel')),
              TextButton(
                  onPressed: () => Navigator.pop(x, true),
                  child: Text(confirmLabel))
            ]))) ??
    false;
