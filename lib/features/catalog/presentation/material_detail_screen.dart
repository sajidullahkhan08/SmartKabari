import 'package:flutter/widgets.dart';
import '../../shared/presentation/placeholder_screen.dart';

class MaterialDetailScreen extends StatelessWidget {
  const MaterialDetailScreen({super.key, required this.materialId});
  final String materialId;
  @override
  Widget build(BuildContext c) =>
      const PlaceholderScreen(title: 'Material details');
}
