import 'package:flutter/material.dart';
import '../../../core/widgets/widgets.dart';

class SignUpScreen extends StatelessWidget {
  const SignUpScreen({super.key});
  @override
  Widget build(BuildContext c) => const PaperScaffold(
      child: Center(
          child: EmptyState(
              title: 'Create an account',
              message:
                  'Sign-up will be connected to Supabase authentication.')));
}
