import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/error/app_failure.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/widgets.dart';

/// Shared shell for every auth screen: centred brand wordmark, centred serif
/// title + one-line subtitle, then the screen's content (usually a single
/// [AppCard] holding the form) and an optional footer link area.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    super.key,
    required this.title,
    this.subtitle,
    required this.children,
    this.footer = const [],
    this.showWordmark = true,
  });

  final String title;
  final String? subtitle;
  final List<Widget> children;
  final List<Widget> footer;
  final bool showWordmark;

  @override
  Widget build(BuildContext context) {
    return PaperScaffold(
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(top: AppTokens.space24, bottom: 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (showWordmark) ...[
              const Center(child: BrandMark.wordmark(size: 76)),
              const SizedBox(height: AppTokens.space24),
            ],
            PageHeader(
              title: title,
              subtitle: subtitle,
              center: true,
              bottomGap: AppTokens.space24,
            ),
            ...children,
            if (footer.isNotEmpty) ...[
              const SizedBox(height: AppTokens.space12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: footer,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Green confirmation banner used when an email has been verified or a
/// recovery/verification step has completed.
class VerifiedBanner extends StatelessWidget {
  const VerifiedBanner({super.key, required this.title, this.message});

  final String title;
  final String? message;

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppTokens.space12),
        decoration: BoxDecoration(
          color: colors.mossSoft,
          borderRadius: BorderRadius.circular(AppTokens.radiusSm),
          border: Border(left: BorderSide(color: colors.moss, width: 3)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.verified_outlined, size: 22, color: colors.moss),
            const SizedBox(width: AppTokens.space8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTypography.bodyStrong.copyWith(color: colors.ink),
                  ),
                  if (message != null) ...[
                    const SizedBox(height: AppTokens.space4),
                    Text(
                      message!,
                      style:
                          AppTypography.caption.copyWith(color: colors.inkSoft),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Red inline error banner with a live region for TalkBack.
class AuthErrorBanner extends StatelessWidget {
  const AuthErrorBanner({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppTokens.space12),
        decoration: BoxDecoration(
          color: colors.rustSoft,
          borderRadius: BorderRadius.circular(AppTokens.radiusSm),
          border: Border(left: BorderSide(color: colors.rust, width: 2)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.error_outline, size: 20, color: colors.rust),
            const SizedBox(width: AppTokens.space8),
            Expanded(
              child: Text(
                message,
                style: AppTypography.body.copyWith(color: colors.rust),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Resend button with a visible cooldown so users cannot hammer the email
/// endpoint and always know when another email can be requested.
class ResendCodeButton extends StatefulWidget {
  const ResendCodeButton({
    super.key,
    required this.onResend,
    this.cooldown = const Duration(seconds: 60),
    this.startCoolingDown = true,
    this.label = 'Resend code',
    this.successMessage = 'A new code is on its way. Check your inbox.',
  });

  final Future<AppFailure?> Function() onResend;
  final Duration cooldown;
  final bool startCoolingDown;

  /// Idle label, for example `Resend code` or `Resend email`.
  final String label;
  final String successMessage;

  @override
  State<ResendCodeButton> createState() => _ResendCodeButtonState();
}

class _ResendCodeButtonState extends State<ResendCodeButton> {
  Timer? _timer;
  int _remaining = 0;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    if (widget.startCoolingDown) _startCooldown();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startCooldown() {
    _timer?.cancel();
    setState(() => _remaining = widget.cooldown.inSeconds);
    if (_remaining <= 0) return;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        _remaining -= 1;
        if (_remaining <= 0) {
          _remaining = 0;
          timer.cancel();
        }
      });
    });
  }

  Future<void> _resend() async {
    if (_sending || _remaining > 0) return;
    setState(() => _sending = true);
    final failure = await widget.onResend();
    if (!mounted) return;
    setState(() => _sending = false);
    if (failure != null) {
      showAppSnack(context, failure.message, isError: true);
      return;
    }
    showAppSnack(context, widget.successMessage);
    _startCooldown();
  }

  @override
  Widget build(BuildContext context) {
    final waiting = _remaining > 0;
    final enabled = !waiting && !_sending;
    return SecondaryButton(
      label: waiting
          ? '${widget.label} in ${_remaining}s'
          : _sending
              ? 'Sending…'
              : widget.label,
      icon: Icons.mail_outline,
      onPressed: enabled ? _resend : null,
    );
  }
}
