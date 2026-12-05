import 'package:flutter/widgets.dart';
import '../../../domain/inputs/booking_item_input.dart';
import '../../shared/presentation/placeholder_screen.dart';

class RequestPickupScreen extends StatelessWidget {
  const RequestPickupScreen({super.key, this.initialItems});
  final List<BookingItemInput>? initialItems;
  @override
  Widget build(BuildContext c) =>
      const PlaceholderScreen(title: 'Request pickup');
}
