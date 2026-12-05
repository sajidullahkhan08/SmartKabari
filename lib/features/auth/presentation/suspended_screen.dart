import 'package:flutter/material.dart';
import '../../../core/widgets/widgets.dart';

class SuspendedScreen extends StatelessWidget {
  const SuspendedScreen({super.key});
  @override
  Widget build(BuildContext c) => const PaperScaffold(
      child: Center(
          child: EmptyState(
              title: 'Your account is suspended',
              message: 'Contact the project team for help.')));
}
