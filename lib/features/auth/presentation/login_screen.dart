import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/providers.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/validators/validators.dart';
import '../../../core/widgets/widgets.dart';
import 'auth_widgets.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  String? _emailError;
  String? _passwordError;
  String? _formError;
  bool _needsVerification = false;
  bool _obscure = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final emailError = Validators.email(_email.text);
    final passwordError =
        _password.text.isEmpty ? 'Enter your password.' : null;
    setState(() {
      _emailError = emailError;
      _passwordError = passwordError;
      _formError = null;
      _needsVerification = false;
    });
    if (emailError != null || passwordError != null) return;

    final failure = await ref
        .read(authControllerProvider.notifier)
        .signIn(_email.text, _password.text);

    if (failure != null && mounted) {
      setState(() {
        _formError = failure.message;
        _needsVerification = failure.code == 'email_not_confirmed';
      });
    }
  }

  void _verifyEmail() {
    final email = Uri.encodeQueryComponent(_email.text.trim());
    context.go('${AppRoutes.verifyEmail}?email=$email');
  }

  @override
  Widget build(BuildContext context) {
    final loading = ref.watch(authActionProvider);
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;

    return PaperScaffold(
      child: ListView(
        padding: const EdgeInsets.symmetric(vertical: 48),
        children: [
          Text('SmartKabari',
              style: AppTypography.display.copyWith(color: colors.ink)),
          const SizedBox(height: AppTokens.space8),
          Text('Scrap pickup, weighed honestly.',
              style: AppTypography.body.copyWith(color: colors.inkSoft)),
          const SizedBox(height: AppTokens.space32),
          AppTextField(
            label: 'Email',
            controller: _email,
            error: _emailError,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.email],
          ),
          const SizedBox(height: 12),
          AppTextField(
            label: 'Password',
            controller: _password,
            error: _passwordError,
            obscureText: _obscure,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.password],
            suffix: IconButton(
              tooltip: _obscure ? 'Show password' : 'Hide password',
              onPressed: () => setState(() => _obscure = !_obscure),
              icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off),
            ),
          ),
          if (_formError != null) ...[
            const SizedBox(height: AppTokens.space12),
            AuthErrorBanner(message: _formError!),
          ],
          if (_needsVerification) ...[
            const SizedBox(height: AppTokens.space12),
            SecondaryButton(
              label: 'Verify your email',
              icon: Icons.mark_email_read_outlined,
              onPressed: loading ? null : _verifyEmail,
            ),
          ],
          const SizedBox(height: 24),
          PrimaryButton(
            label: 'Sign in',
            loading: loading,
            onPressed: loading ? null : _submit,
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed:
                loading ? null : () => context.go(AppRoutes.forgotPassword),
            child: const Text('Forgot password?'),
          ),
          TextButton(
            onPressed: loading ? null : () => context.go(AppRoutes.signup),
            child: const Text('Create an account'),
          ),
        ],
      ),
    );
  }
}
