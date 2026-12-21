import 'dart:async';

import 'package:flutter/material.dart';

import '../config/env.dart';
import '../connectivity/connectivity_bus.dart';
import '../theme/app_colors.dart';
import '../theme/app_tokens.dart';
import '../theme/app_typography.dart';

/// Compact banner shown at the top of every [PaperScaffold] when requests
/// fail with a network error. While offline it retries automatically every
/// few seconds and refreshes root data providers once the connection returns.
class OfflineBanner extends StatefulWidget {
  const OfflineBanner({super.key});

  @override
  State<OfflineBanner> createState() => _OfflineBannerState();
}

class _OfflineBannerState extends State<OfflineBanner> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    ConnectivityBus.instance.offline.addListener(_sync);
    _sync();
  }

  @override
  void dispose() {
    ConnectivityBus.instance.offline.removeListener(_sync);
    _timer?.cancel();
    super.dispose();
  }

  void _sync() {
    if (!mounted) return;
    final offline = ConnectivityBus.instance.isOffline;
    if (offline) {
      if (Env.isConfigured) {
        _timer ??= Timer.periodic(const Duration(seconds: 8), (_) {
          ConnectivityBus.instance.ping();
        });
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && ConnectivityBus.instance.isOffline) {
          ConnectivityBus.instance.ping();
        }
      });
    } else {
      _timer?.cancel();
      _timer = null;
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final colors =
        Theme.of(context).extension<KraftColors>() ?? KraftColors.light;
    return ValueListenableBuilder<bool>(
      valueListenable: ConnectivityBus.instance.offline,
      builder: (context, offline, _) {
        if (!offline) return const SizedBox.shrink();
        return ValueListenableBuilder<bool>(
          valueListenable: ConnectivityBus.instance.retrying,
          builder: (context, retrying, _) => Semantics(
            liveRegion: true,
            child: Container(
              width: double.infinity,
              color: colors.ochreSoft,
              padding: const EdgeInsets.symmetric(
                horizontal: AppTokens.space16,
                vertical: AppTokens.space8,
              ),
              child: Row(
                children: [
                  Icon(Icons.cloud_off, size: 18, color: colors.ochreInk),
                  const SizedBox(width: AppTokens.space8),
                  Expanded(
                    child: Text(
                      retrying
                          ? 'Checking connection…'
                          : "You're offline. Retrying automatically…",
                      style: AppTypography.caption
                          .copyWith(color: colors.ochreInk),
                    ),
                  ),
                  TextButton(
                    onPressed:
                        retrying ? null : () => ConnectivityBus.instance.ping(),
                    style: TextButton.styleFrom(
                      foregroundColor: colors.ochreInk,
                      minimumSize: const Size(48, 48),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTokens.space8,
                      ),
                    ),
                    child: const Text('Retry now'),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
