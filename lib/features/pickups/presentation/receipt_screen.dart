import 'package:flutter/widgets.dart';
import '../../shared/presentation/placeholder_screen.dart';

class ReceiptScreen extends StatelessWidget {
  const ReceiptScreen({super.key, required this.bookingId});
  final String bookingId;
  @override
  Widget build(BuildContext c) => const PlaceholderScreen(title: 'Receipt');
}
