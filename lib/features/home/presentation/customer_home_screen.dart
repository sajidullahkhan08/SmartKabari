import 'package:flutter/material.dart';
import '../../../core/widgets/widgets.dart';

class CustomerHomeScreen extends StatelessWidget {
  const CustomerHomeScreen({super.key});
  @override
  Widget build(BuildContext c) => const PaperScaffold(
      child: Center(
          child: EmptyState(
              title: 'Welcome to SmartKabari',
              message: 'Your pickup ledger will appear here.')));
}
