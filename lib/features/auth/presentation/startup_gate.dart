import 'package:flutter/material.dart';
import '../../../core/widgets/widgets.dart';

class StartupGate extends StatelessWidget {
  const StartupGate({super.key});
  @override
  Widget build(BuildContext c) => const PaperScaffold(child: LoadingBlock());
}
