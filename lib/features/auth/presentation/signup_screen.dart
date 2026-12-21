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

class SignUpScreen extends ConsumerStatefulWidget {
  const SignUpScreen({super.key, this.initialRole});
  final UserRole? initialRole;

  @override
  ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
}

class _RoleOption extends StatelessWidget {
  const _RoleOption({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppTokens.radiusSm),
          child: AnimatedContainer(
            duration: AppTokens.durationFast,
            curve: AppTokens.curveEnter,
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? colors.moss : colors.paperRaised,
              borderRadius: BorderRadius.circular(AppTokens.radiusSm),
              border: Border.all(
                color: selected ? colors.moss : colors.ruleStrong,
                width: 1.5,
              ),
            ),
            child: Text(
              label,
              style: AppTypography.label.copyWith(
                color: selected
                    ? (colors.isDark ? colors.paper : colors.paperRaised)
                    : colors.ink,
              ),
            ),
          ),
        ),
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

    return PaperScaffold(
      child: ListView(
        padding: const EdgeInsets.symmetric(vertical: 32),
        children: [
          Text('Create an account',
              style: AppTypography.h1.copyWith(color: colors.ink)),
          const SizedBox(height: 24),
          AppTextField(
            label: 'Full name',
            controller: _name,
            error: _nameError,
            maxLength: 80,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.name],
          ),
          const SizedBox(height: 12),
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
          const SizedBox(height: 12),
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
            helper: 'At least 8 characters.',
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.newPassword],
            suffix: IconButton(
              tooltip: _obscure ? 'Show password' : 'Hide password',
              onPressed: () => setState(() => _obscure = !_obscure),
              icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off),
            ),
          ),
          const SizedBox(height: 16),
          Text('I am a',
              style: AppTypography.label.copyWith(color: colors.inkSoft)),
          const SizedBox(height: 8),
          Row(
            children: [
              for (final role in UserRole.values) ...[
                if (role != UserRole.values.first)
                  const SizedBox(width: AppTokens.space8),
                Expanded(
                  child: _RoleOption(
                    label:
                        role == UserRole.customer ? 'CUSTOMER' : 'KABARIWALA',
                    selected: _role == role,
                    onTap: loading ? null : () => setState(() => _role = role),
                  ),
                ),
              ],
            ],
          ),
          if (_role == UserRole.collector) ...[
            const SizedBox(height: 8),
            InfoNote(
              text: ref.watch(emailOtpEnabledProvider)
                  ? 'First verify your email with a 6-digit code, then an admin reviews your Kabariwala account before you can accept pickups.'
                  : 'First verify your email using the link we send you, then an admin reviews your Kabariwala account before you can accept pickups.',
            ),
          ],
          if (_formError != null) ...[
            const SizedBox(height: AppTokens.space12),
            Container(
              padding: const EdgeInsets.all(AppTokens.space12),
              decoration: BoxDecoration(
                color: colors.rustSoft,
                border: Border(left: BorderSide(color: colors.rust, width: 2)),
                borderRadius: BorderRadius.circular(AppTokens.radiusSm),
              ),
              child: Text(
                _formError!,
                style: AppTypography.body.copyWith(color: colors.rust),
              ),
            ),
          ],
          const SizedBox(height: 24),
          PrimaryButton(
            label: 'Create account',
            loading: loading,
            onPressed: loading ? null : _submit,
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: loading ? null : () => context.go(AppRoutes.login),
            child: const Text('I already have an account'),
          ),
        ],
      ),
    );
  }
}
