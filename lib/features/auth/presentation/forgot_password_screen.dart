import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/providers.dart';
import '../../../core/error/app_failure.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/validators/validators.dart';
import '../../../core/widgets/widgets.dart';
import 'auth_widgets.dart';

/// Password reset request.
///
/// By default it sends a reset link that the user opens on this phone (the
/// free-plan default template) and the recovery deep link opens the
/// set-new-password screen. When [emailOtpEnabledProvider] is true it also
/// accepts a 6-digit recovery code.
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _email = TextEditingController();
  final _code = TextEditingController();
  String? _emailError;
  String? _codeError;
  String? _formError;
  bool _emailSent = false;
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _sendReset() async {
    final emailError = Validators.email(_email.text);
    setState(() {
      _emailError = emailError;
      _formError = null;
    });
    if (emailError != null) return;

    setState(() => _busy = true);
    final failure = await ref
        .read(authControllerProvider.notifier)
        .requestPasswordReset(_email.text);
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (failure == null) {
        _emailSent = true;
      } else {
        _formError = failure.message;
      }
    });
  }

  Future<AppFailure?> _resend() => ref
      .read(authControllerProvider.notifier)
      .requestPasswordReset(_email.text);

  Future<void> _verifyCode() async {
    final code = _code.text.trim();
    final codeError = RegExp(r'^\d{6}$').hasMatch(code)
        ? null
        : 'Enter the 6-digit code from your email.';
    setState(() {
      _codeError = codeError;
      _formError = null;
    });
    if (codeError != null) return;

    setState(() => _busy = true);
    final failure = await ref
        .read(authControllerProvider.notifier)
        .verifyRecoveryOtp(_email.text, code);
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (failure != null) _formError = failure.message;
    });
    if (failure == null && mounted) {
      context.go(AppRoutes.resetPassword);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    final otpEnabled = ref.watch(emailOtpEnabledProvider);
    final email = _email.text.trim();

    return PaperScaffold(
      child: ListView(
        padding: const EdgeInsets.symmetric(vertical: 32),
        children: [
          Text(
            _emailSent
                ? (otpEnabled ? 'Enter reset code' : 'Check your inbox')
                : 'Reset your password',
            style: AppTypography.h1.copyWith(color: colors.ink),
          ),
          const SizedBox(height: AppTokens.space8),
          Text(
            _emailSent
                ? (otpEnabled
                    ? 'Enter the 6-digit code we sent to $email, then choose a new password.'
                    : 'We sent a password reset link to $email. Open it on this phone to choose a new password.')
                : (otpEnabled
                    ? 'Enter the email on your account and we will send a 6-digit reset code.'
                    : 'Enter the email on your account and we will send a password reset link.'),
            style: AppTypography.body.copyWith(color: colors.inkSoft),
          ),
          const SizedBox(height: AppTokens.space24),
          if (!_emailSent) ...[
            AppTextField(
              label: 'Email',
              controller: _email,
              error: _emailError,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.email],
            ),
            if (_formError != null) ...[
              const SizedBox(height: AppTokens.space12),
              AuthErrorBanner(message: _formError!),
            ],
            const SizedBox(height: AppTokens.space24),
            PrimaryButton(
              label: otpEnabled ? 'Send reset code' : 'Send reset link',
              loading: _busy,
              onPressed: _busy ? null : _sendReset,
            ),
          ] else if (otpEnabled) ...[
            AppTextField(
              label: '6-digit reset code',
              controller: _code,
              error: _codeError,
              keyboardType: TextInputType.number,
              maxLength: 6,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.oneTimeCode],
            ),
            if (_formError != null) ...[
              const SizedBox(height: AppTokens.space12),
              AuthErrorBanner(message: _formError!),
            ],
            const SizedBox(height: AppTokens.space24),
            PrimaryButton(
              label: 'Verify code',
              loading: _busy,
              onPressed: _busy ? null : _verifyCode,
            ),
            const SizedBox(height: AppTokens.space12),
            ResendCodeButton(onResend: _resend),
            const SizedBox(height: AppTokens.space8),
            TextButton(
              onPressed: _busy ? null : _resetForm,
              child: const Text('Use a different email'),
            ),
          ] else ...[
            if (_formError != null) ...[
              AuthErrorBanner(message: _formError!),
              const SizedBox(height: AppTokens.space12),
            ],
            ResendCodeButton(
              onResend: _resend,
              label: 'Resend email',
              successMessage:
                  'A new password reset email is on its way. Check your inbox.',
            ),
            const SizedBox(height: AppTokens.space16),
            const InfoNote(
              text:
                  'Open the link in the email on this phone. It returns to SmartKabari and opens the screen to choose a new password.',
            ),
            const SizedBox(height: AppTokens.space8),
            TextButton(
              onPressed: _busy ? null : _resetForm,
              child: const Text('Use a different email'),
            ),
          ],
          const SizedBox(height: AppTokens.space16),
          TextButton(
            onPressed: _busy ? null : () => context.go(AppRoutes.login),
            child: const Text('Back to sign in'),
          ),
        ],
      ),
    );
  }

  void _resetForm() {
    setState(() {
      _emailSent = false;
      _code.clear();
      _formError = null;
      _codeError = null;
    });
  }
}
