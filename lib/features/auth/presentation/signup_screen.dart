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
import '../../../domain/enums.dart';
import 'auth_widgets.dart';

class SignUpScreen extends ConsumerStatefulWidget {
  const SignUpScreen({super.key, this.initialRole});
  final UserRole? initialRole;

  @override
  ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
}

class _RoleOption extends StatelessWidget {
  const _RoleOption({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    return SelectableCard(
      selected: selected,
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            selected ? Icons.check_circle : icon,
            size: AppTokens.iconMd,
            color: selected ? colors.moss : colors.inkSoft,
          ),
          const SizedBox(height: AppTokens.space8),
          Text(
            label,
            textAlign: TextAlign.center,
            style: AppTypography.label.copyWith(color: colors.ink),
          ),
        ],
      ),
    );
  }
}

class _SignUpScreenState extends ConsumerState<SignUpScreen> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  UserRole _role = UserRole.customer;
  String? _nameError;
  String? _phoneError;
  String? _emailError;
  String? _passwordError;
  String? _formError;
  bool _obscure = true;

  @override
  void initState() {
    super.initState();
    _role = widget.initialRole ?? UserRole.customer;
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _name.text.trim();
    final phone = _phone.text.trim();
    final nameError = name.length < 2 || name.length > 80
        ? 'Enter your full name (2–80 characters).'
        : null;
    final phoneError = Validators.phone(phone)
        ? null
        : 'Enter a valid Pakistani mobile number.';
    final emailError = Validators.email(_email.text);
    final passwordError =
        _password.text.length < 8 ? 'Use at least 8 characters.' : null;

    setState(() {
      _nameError = nameError;
      _phoneError = phoneError;
      _emailError = emailError;
      _passwordError = passwordError;
      _formError = null;
    });
    if ([nameError, phoneError, emailError, passwordError]
        .any((error) => error != null)) {
      return;
    }

    final result = await ref.read(authControllerProvider.notifier).signUp(
          fullName: name,
          phone: phone,
          email: _email.text,
          password: _password.text,
          role: _role,
        );

    if (!mounted) return;
    switch (result) {
      case SignUpNeedsVerification(:final email):
        context.go(
          '${AppRoutes.verifyEmail}?email=${Uri.encodeQueryComponent(email)}',
        );
      case SignUpFailed(:final failure):
        setState(() => _formError = failure.message);
      case SignUpSignedIn():
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final loading = ref.watch(authActionProvider);
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;

    return AuthScaffold(
      title: 'Create your account',
      subtitle: 'It takes a minute. Rates and pickups are free to use.',
      footer: [
        TextButton(
          onPressed: loading ? null : () => context.go(AppRoutes.login),
          child: const Text('I already have an account'),
        ),
      ],
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'I am a',
                style: AppTypography.label.copyWith(color: colors.inkSoft),
              ),
              const SizedBox(height: AppTokens.space8),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final role in UserRole.values) ...[
                      if (role != UserRole.values.first)
                        const SizedBox(width: AppTokens.space12),
                      Expanded(
                        child: _RoleOption(
                          icon: role == UserRole.customer
                              ? Icons.home_work_outlined
                              : Icons.local_shipping_outlined,
                          label: role == UserRole.customer
                              ? 'CUSTOMER'
                              : 'KABARIWALA',
                          selected: _role == role,
                          onTap: loading
                              ? null
                              : () => setState(() => _role = role),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (_role == UserRole.collector) ...[
                const SizedBox(height: AppTokens.space12),
                InfoNote(
                  text: ref.watch(emailOtpEnabledProvider)
                      ? 'First verify your email with a 6-digit code, then an admin reviews your Kabariwala account before you can accept pickups.'
                      : 'First verify your email using the link we send you, then an admin reviews your Kabariwala account before you can accept pickups.',
                ),
              ],
              const SizedBox(height: AppTokens.space20),
              AppTextField(
                label: 'Full name',
                controller: _name,
                error: _nameError,
                maxLength: 80,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.name],
              ),
              const SizedBox(height: AppTokens.space16),
              AppTextField(
                label: 'Mobile number',
                controller: _phone,
                error: _phoneError,
                keyboardType: TextInputType.phone,
                maxLength: 13,
                helper: '03XX XXXXXXX or +92 3XX XXXXXXX',
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.telephoneNumber],
              ),
              const SizedBox(height: AppTokens.space16),
              AppTextField(
                label: 'Email',
                controller: _email,
                error: _emailError,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
              ),
              const SizedBox(height: AppTokens.space16),
              AppTextField(
                label: 'Password',
                controller: _password,
                error: _passwordError,
                obscureText: _obscure,
                helper: 'At least 8 characters.',
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.newPassword],
                suffix: IconButton(
                  tooltip: _obscure ? 'Show password' : 'Hide password',
                  onPressed: () => setState(() => _obscure = !_obscure),
                  icon:
                      Icon(_obscure ? Icons.visibility : Icons.visibility_off),
                ),
              ),
              if (_formError != null) ...[
                const SizedBox(height: AppTokens.space12),
                AuthErrorBanner(message: _formError!),
              ],
              const SizedBox(height: AppTokens.space20),
              PrimaryButton(
                label: 'Create account',
                expand: true,
                loading: loading,
                onPressed: loading ? null : _submit,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
