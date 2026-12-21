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

/// Post-signup check-inbox screen.
///
/// By default it guides the user to open the confirmation link from their
/// email on this phone (the free-plan default template). When
/// [emailOtpEnabledProvider] is true it also accepts a 6-digit code.
class VerifyEmailScreen extends ConsumerStatefulWidget {
  const VerifyEmailScreen({super.key, required this.email});

  final String email;

  @override
  ConsumerState<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends ConsumerState<VerifyEmailScreen> {
  late final TextEditingController _emailController;
  final _codeController = TextEditingController();
  String? _emailError;
  String? _codeError;
  String? _formError;
  String? _infoMessage;
  bool _verifying = false;
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController(text: widget.email.trim());
  }

  @override
  void dispose() {
    _emailController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  String get _email => _emailController.text.trim();

  Future<void> _verify() async {
    final emailError = Validators.email(_email);
    final code = _codeController.text.trim();
    final codeError = RegExp(r'^\d{6}$').hasMatch(code)
        ? null
        : 'Enter the 6-digit code from your email.';
    setState(() {
      _emailError = emailError;
      _codeError = codeError;
      _formError = null;
      _infoMessage = null;
    });
    if (emailError != null || codeError != null) return;

    setState(() => _verifying = true);
    final failure = await ref
        .read(authControllerProvider.notifier)
        .verifySignupOtp(_email, code);
    if (!mounted) return;
    setState(() => _verifying = false);
    if (failure != null) {
      setState(() => _formError = failure.message);
    } else {
      showAppSnack(context, 'Email verified.');
    }
    // On success Supabase emits a session, the auth controller reloads the
    // profile and the router moves to home or the pending review screen.
  }

  /// Fallback for link mode: the deep link signs the user in automatically,
  /// but if the app already came back to the foreground we re-check the
  /// session/profile here.
  Future<void> _checkLinkOpened() async {
    setState(() {
      _formError = null;
      _infoMessage = null;
      _checking = true;
    });
    await ref.read(authControllerProvider.notifier).refresh();
    if (!mounted) return;
    final state = ref.read(authControllerProvider);
    final profile = state.valueOrNull;
    setState(() {
      _checking = false;
      if (profile == null) {
        if (state.hasError) {
          _formError =
              'We could not check your email right now. Check your internet and try again.';
        } else {
          _infoMessage =
              "We haven't received your confirmation yet. Open the link from your email on this phone, then try again.";
        }
      }
    });
    // With a session the router leaves this screen automatically (home or
    // pending approval).
  }

  Future<AppFailure?> _resend() async {
    if (widget.email.trim().isEmpty) {
      final emailError = Validators.email(_email);
      if (emailError != null) {
        setState(() => _emailError = emailError);
        return const AppFailure(
          code: 'INVALID_EMAIL',
          message: 'Enter a valid email address.',
          isRetryable: false,
        );
      }
    }
    setState(() {
      _formError = null;
      _infoMessage = null;
    });
    return ref.read(authControllerProvider.notifier).resendSignupEmail(_email);
  }

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    final hasEmail = widget.email.trim().isNotEmpty;
    final otpEnabled = ref.watch(emailOtpEnabledProvider);

    return PaperScaffold(
      child: ListView(
        padding: const EdgeInsets.symmetric(vertical: 32),
        children: [
          Icon(Icons.mark_email_read_outlined, size: 44, color: colors.moss),
          const SizedBox(height: AppTokens.space16),
          Text(
            'Check your inbox',
            style: AppTypography.h1.copyWith(color: colors.ink),
          ),
          const SizedBox(height: AppTokens.space8),
          Text(
            otpEnabled
                ? (hasEmail
                    ? 'We sent a 6-digit verification code to $_email.'
                    : 'Enter your email address to verify your account.')
                : (hasEmail
                    ? 'We sent a confirmation link to $_email. Open it on this phone to verify your email and sign in.'
                    : 'Enter your email address to resend the confirmation link.'),
            style: AppTypography.body.copyWith(color: colors.inkSoft),
          ),
          const SizedBox(height: AppTokens.space24),
          if (!hasEmail) ...[
            AppTextField(
              label: 'Email',
              controller: _emailController,
              error: _emailError,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
            ),
            const SizedBox(height: AppTokens.space12),
          ],
          if (otpEnabled) ...[
            AppTextField(
              label: '6-digit code',
              controller: _codeController,
              error: _codeError,
              keyboardType: TextInputType.number,
              maxLength: 6,
              helper: 'Type the code from the email. It expires soon.',
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.oneTimeCode],
            ),
            if (_formError != null) ...[
              const SizedBox(height: AppTokens.space12),
              AuthErrorBanner(message: _formError!),
            ],
            const SizedBox(height: AppTokens.space24),
            PrimaryButton(
              label: 'Verify email',
              loading: _verifying,
              onPressed: _verifying ? null : _verify,
            ),
            const SizedBox(height: AppTokens.space12),
            ResendCodeButton(onResend: _resend),
            const SizedBox(height: AppTokens.space16),
            const InfoNote(
              text:
                  'You can also open the verification link on this phone; it returns to SmartKabari and signs you in.',
            ),
          ] else ...[
            if (_infoMessage != null) ...[
              VerifiedBanner(
                title: 'Still waiting for the link',
                message: _infoMessage,
              ),
              const SizedBox(height: AppTokens.space12),
            ],
            if (_formError != null) ...[
              AuthErrorBanner(message: _formError!),
              const SizedBox(height: AppTokens.space12),
            ],
            PrimaryButton(
              label: "I've opened the link",
              loading: _checking,
              onPressed: _checking ? null : _checkLinkOpened,
            ),
            const SizedBox(height: AppTokens.space12),
            ResendCodeButton(
              onResend: _resend,
              label: 'Resend email',
              successMessage:
                  'A new confirmation email is on its way. Check your inbox.',
            ),
            const SizedBox(height: AppTokens.space16),
            const InfoNote(
              text:
                  'Open the link in the email on this phone. It returns to SmartKabari and finishes signing you in. Keep the email handy in case the link expires.',
            ),
          ],
          const SizedBox(height: AppTokens.space16),
          TextButton(
            onPressed: (_verifying || _checking)
                ? null
                : () => context.go(AppRoutes.login),
            child: const Text('Back to sign in'),
          ),
        ],
      ),
    );
  }
}
