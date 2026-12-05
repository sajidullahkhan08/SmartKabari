import 'package:flutter/material.dart';
import '../../../core/widgets/widgets.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});
  @override
  Widget build(BuildContext c) => PaperScaffold(
      child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            const Text('SmartKabari'),
            const AppTextField(label: 'Email'),
            const AppTextField(label: 'Password', obscureText: true),
            const SizedBox(height: 16),
            PrimaryButton(label: 'Sign in', onPressed: () {}),
            TextButton(onPressed: () {}, child: const Text('Create an account'))
          ])));
}
