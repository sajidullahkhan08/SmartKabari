import 'package:flutter/widgets.dart';
import '../../shared/presentation/placeholder_screen.dart';

class CollectorWeighScreen extends StatelessWidget {
  const CollectorWeighScreen({super.key, required this.bookingId});
  final String bookingId;
  @override
  Widget build(BuildContext c) =>
      const PlaceholderScreen(title: 'Record weights');
}
