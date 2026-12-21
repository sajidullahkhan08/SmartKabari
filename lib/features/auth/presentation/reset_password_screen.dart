import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/widgets.dart';
import 'auth_widgets.dart';

/// Final password-recovery step after a recovery deep link (default) or an
/// optional recovery code. The router keeps recovery sessions here until they
/// finish or cancel.
class ResetPasswordScreen extends ConsumerStatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  ConsumerState<ResetPasswordScreen> createState() =>
      _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends ConsumerState<ResetPasswordScreen> {
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  String? _passwordError;
  String? _confirmError;
  String? _formError;
  bool _obscure = true;
  bool _busy = false;

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final passwordError =
        _password.text.length < 8 ? 'Use at least 8 characters.' : null;
    final confirmError =
        _confirm.text != _password.text ? 'Passwords do not match.' : null;
    setState(() {
      _passwordError = passwordError;
      _confirmError = confirmError;
      _formError = null;
    });
    if (passwordError != null || confirmError != null) return;

    setState(() => _busy = true);
    final failure = await ref
        .read(authControllerProvider.notifier)
        .updatePassword(_password.text);
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (failure != null) _formError = failure.message;
    });
    if (failure == null && mounted) {
      showAppSnack(context, 'Password updated. You are signed in.');
    }
  }

  Future<void> _cancel() async {
    setState(() => _busy = true);
    await ref.read(authControllerProvider.notifier).cancelPasswordRecovery();
  }

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;

    return PaperScaffold(
      child: ListView(
        padding: const EdgeInsets.symmetric(vertical: 32),
        children: [
          Text(
            'Choose a new password',
            style: AppTypography.h1.copyWith(color: colors.ink),
          ),
          const SizedBox(height: AppTokens.space8),
          Text(
            'Use at least 8 characters. You will stay signed in after saving.',
            style: AppTypography.body.copyWith(color: colors.inkSoft),
          ),
          const SizedBox(height: AppTokens.space24),
          AppTextField(
            label: 'New password',
            controller: _password,
            error: _passwordError,
            obscureText: _obscure,
            helper: 'At least 8 characters.',
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.newPassword],
            suffix: IconButton(
              tooltip: _obscure ? 'Show password' : 'Hide password',
              onPressed: () => setState(() => _obscure = !_obscure),
              icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off),
            ),
          ),
          const SizedBox(height: AppTokens.space12),
          AppTextField(
            label: 'Confirm new password',
            controller: _confirm,
            error: _confirmError,
            obscureText: _obscure,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.newPassword],
          ),
          if (_formError != null) ...[
            const SizedBox(height: AppTokens.space12),
            AuthErrorBanner(message: _formError!),
          ],
          const SizedBox(height: AppTokens.space24),
          PrimaryButton(
            label: 'Save new password',
            loading: _busy,
            onPressed: _busy ? null : _save,
          ),
          const SizedBox(height: AppTokens.space8),
          TextButton(
            onPressed: _busy ? null : _cancel,
            child: const Text('Cancel and sign out'),
          ),
        ],
      ),
    );
  }
}
