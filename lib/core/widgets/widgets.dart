import 'package:flutter/material.dart';
import '../formatting/money.dart';
import '../../domain/enums.dart';

class PaperScaffold extends StatelessWidget {
  const PaperScaffold({super.key, required this.child, this.appBar});
  final Widget child;
  final PreferredSizeWidget? appBar;
  @override
  Widget build(BuildContext c) => Scaffold(appBar: appBar, body: child);
}

class SectionHeader extends StatelessWidget {
  const SectionHeader(
      {super.key, required this.kicker, required this.title, this.trailing});
  final String kicker, title;
  final Widget? trailing;
  @override
  Widget build(BuildContext c) => Row(children: [
        Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
              Text(kicker),
              Text(title, style: Theme.of(c).textTheme.titleLarge)
            ])),
        if (trailing != null) trailing!
      ]);
}

class PrimaryButton extends StatelessWidget {
  const PrimaryButton(
      {super.key,
      required this.label,
      required this.onPressed,
      this.loading = false});
  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  @override
  Widget build(BuildContext c) => SizedBox(
      width: double.infinity,
      height: 48,
      child: ElevatedButton(
          onPressed: loading ? null : onPressed,
          child: loading ? const CircularProgressIndicator() : Text(label)));
}

class SecondaryButton extends StatelessWidget {
  const SecondaryButton(
      {super.key, required this.label, required this.onPressed});
  final String label;
  final VoidCallback? onPressed;
  @override
  Widget build(BuildContext c) => SizedBox(
      height: 48,
      child: OutlinedButton(onPressed: onPressed, child: Text(label)));
}

class AppTextField extends StatelessWidget {
  const AppTextField(
      {super.key,
      required this.label,
      this.controller,
      this.obscureText = false,
      this.keyboardType,
      this.errorText});
  final String label;
  final TextEditingController? controller;
  final bool obscureText;
  final TextInputType? keyboardType;
  final String? errorText;
  @override
  Widget build(BuildContext c) => TextField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      decoration: InputDecoration(labelText: label, errorText: errorText));
}

class KgField extends AppTextField {
  const KgField(
      {super.key, required super.label, super.controller, super.errorText});
}

class MoneyText extends StatelessWidget {
  const MoneyText(this.paisa, {super.key, this.style});
  final int paisa;
  final TextStyle? style;
  @override
  Widget build(BuildContext c) => Text(Money.format(paisa), style: style);
}

class StampChip extends StatelessWidget {
  const StampChip({super.key, required this.status});
  final BookingStatus status;
  @override
  Widget build(BuildContext c) => Chip(label: Text(status.label));
}

class EmptyState extends StatelessWidget {
  const EmptyState(
      {super.key, required this.title, required this.message, this.action});
  final String title, message;
  final Widget? action;
  @override
  Widget build(BuildContext c) => Center(
      child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(title),
            Text(message),
            if (action != null) action!
          ])));
}

class ErrorState extends StatelessWidget {
  const ErrorState({super.key, required this.message, this.onRetry});
  final String message;
  final VoidCallback? onRetry;
  @override
  Widget build(BuildContext c) => EmptyState(
      title: 'Could not load this',
      message: message,
      action: onRetry == null
          ? null
          : SecondaryButton(label: 'Try again', onPressed: onRetry));
}

class LoadingBlock extends StatelessWidget {
  const LoadingBlock({super.key});
  @override
  Widget build(BuildContext c) =>
      const Center(child: CircularProgressIndicator());
}

class InfoNote extends StatelessWidget {
  const InfoNote({super.key, required this.text});
  final String text;
  @override
  Widget build(BuildContext c) => Card(
      child: Padding(padding: const EdgeInsets.all(12), child: Text(text)));
}

class LedgerTabBar extends StatelessWidget {
  const LedgerTabBar(
      {super.key,
      required this.currentIndex,
      required this.onTap,
      required this.labels});
  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<String> labels;
  @override
  Widget build(BuildContext c) => NavigationBar(
          selectedIndex: currentIndex,
          onDestinationSelected: onTap,
          destinations: [
            for (final l in labels)
              NavigationDestination(
                  icon: const Icon(Icons.circle_outlined), label: l)
          ]);
}

void showAppSnack(BuildContext c, String message, {bool isError = false}) =>
    ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(message)));
Future<bool> showConfirmDialog(BuildContext c,
        {required String title,
        required String message,
        required String confirmLabel,
        bool danger = false}) async =>
    (await showDialog<bool>(
        context: c,
        builder: (c) =>
            AlertDialog(title: Text(title), content: Text(message), actions: [
              TextButton(
                  onPressed: () => Navigator.pop(c, false),
                  child: const Text('Cancel')),
              TextButton(
                  onPressed: () => Navigator.pop(c, true),
                  child: Text(confirmLabel))
            ]))) ??
    false;

class WeighSlipCard extends StatelessWidget {
  const WeighSlipCard({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext c) =>
      Card(child: Padding(padding: const EdgeInsets.all(16), child: child));
}

class ReceiptCard extends WeighSlipCard {
  const ReceiptCard({super.key, required super.child});
}

class PerforatedDivider extends StatelessWidget {
  const PerforatedDivider({super.key});
  @override
  Widget build(BuildContext c) => const Divider();
}

class LedgerRow extends StatelessWidget {
  const LedgerRow({super.key, required this.label, required this.value});
  final String label, value;
  @override
  Widget build(BuildContext c) => Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [Text(label), Text(value)]);
}

class BookingTimeline extends StatelessWidget {
  const BookingTimeline({super.key, required this.status});
  final BookingStatus status;
  @override
  Widget build(BuildContext c) => Text(status.label);
}

class AreaDropdown extends StatelessWidget {
  const AreaDropdown({super.key, required this.value, required this.onChanged});
  final String? value;
  final ValueChanged<String?> onChanged;
  @override
  Widget build(BuildContext c) => DropdownButton<String>(
      value: value, items: const [], onChanged: onChanged);
}

class SlotPicker extends StatelessWidget {
  const SlotPicker({super.key, required this.value, required this.onChanged});
  final String? value;
  final ValueChanged<String?> onChanged;
  @override
  Widget build(BuildContext c) => Text(value ?? 'Choose a slot');
}

class PriceTag extends MoneyText {
  const PriceTag(super.paisa, {super.key});
}
