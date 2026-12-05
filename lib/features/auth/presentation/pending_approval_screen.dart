import 'package:flutter/material.dart';
import '../../../core/widgets/widgets.dart';

class PendingApprovalScreen extends StatelessWidget {
  const PendingApprovalScreen({super.key});
  @override
  Widget build(BuildContext c) => const PaperScaffold(
      child: Center(
          child: EmptyState(
              title: 'Your collector account is being verified.',
              message: 'You can sign out while you wait.')));
}
