import 'package:flutter/widgets.dart';
import '../../shared/presentation/placeholder_screen.dart';

class CollectorJobDetailScreen extends StatelessWidget {
  const CollectorJobDetailScreen({super.key, required this.bookingId});
  final String bookingId;
  @override
  Widget build(BuildContext c) =>
      const PlaceholderScreen(title: 'Pickup details');
}
