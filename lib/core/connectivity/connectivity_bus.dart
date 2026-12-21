import 'dart:io';

import 'package:flutter/foundation.dart';

import '../config/env.dart';

/// A small, dependency-free network status signal.
///
/// Repositories report mapped failures here, and [Expanded] recovery attempts
/// a lightweight health ping. When the signal flips back to online, listeners
/// (root data providers) refresh automatically.
class ConnectivityBus {
  ConnectivityBus._();
  static final ConnectivityBus instance = ConnectivityBus._();

  final ValueNotifier<bool> offline = ValueNotifier<bool>(false);
  final ValueNotifier<bool> retrying = ValueNotifier<bool>(false);
  final ValueNotifier<int> epoch = ValueNotifier<int>(0);

  bool _pinging = false;

  bool get isOffline => offline.value;

  /// Called from the error mapper. A network-class failure flips the banner
  /// on; any other server response proves the connection is alive.
  void reportFailure(String code) {
    if (code == 'NETWORK' || code == 'TIMEOUT') {
      if (!offline.value) offline.value = true;
    } else {
      reportOnline();
    }
  }

  void reportOnline() {
    if (!offline.value) return;
    offline.value = false;
    epoch.value += 1;
  }

  /// Attempts a lightweight health request. Successful responses restore the
  /// online state and bump [epoch] once.
  Future<bool> ping() async {
    if (!Env.isConfigured || _pinging) return !offline.value;
    _pinging = true;
    retrying.value = true;
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 4);
    try {
      final request = await client
          .getUrl(Uri.parse('${Env.supabaseUrl}/auth/v1/health'))
          .timeout(const Duration(seconds: 5));
      final response =
          await request.close().timeout(const Duration(seconds: 5));
      await response.drain<void>();
      if (response.statusCode < 500) {
        reportOnline();
        return true;
      }
      return false;
    } catch (_) {
      return false;
    } finally {
      _pinging = false;
      retrying.value = false;
      client.close(force: true);
    }
  }

  @visibleForTesting
  void reset() {
    offline.value = false;
    retrying.value = false;
    epoch.value = 0;
    _pinging = false;
  }
}
