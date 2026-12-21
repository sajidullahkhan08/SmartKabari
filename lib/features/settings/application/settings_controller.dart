import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../domain/models/app_settings.dart';

/// The settings controller always starts from either values loaded before
/// `runApp` (production) or the safe fallback (tests). A fallback load is
/// kicked off for callers that mount the app without a preloaded value.
final settingsControllerProvider =
    NotifierProvider<SettingsController, AppSettings>(SettingsController.new);

class SettingsController extends Notifier<AppSettings> {
  bool _touched = false;

  @override
  AppSettings build() {
    final initial = ref.read(initialSettingsProvider);
    if (initial != null) return initial;
    Future<void>.microtask(_load);
    return AppSettings.fallback;
  }

  Future<void> _load() async {
    try {
      final loaded = await ref.read(settingsRepositoryProvider).load();
      if (!_touched) state = loaded;
    } catch (_) {
      // Keep the fallback when local storage is unavailable.
    }
  }

  Future<void> _persist(AppSettings next) async {
    _touched = true;
    state = next;
    try {
      await ref.read(settingsRepositoryProvider).save(next);
    } catch (_) {
      // In-memory state still applies for this session.
    }
  }

  Future<void> setTheme(AppThemePreference preference) =>
      _persist(state.copyWith(themePreference: preference));

  Future<void> markWelcomeSeen() => _persist(state.copyWith(welcomeSeen: true));

  Future<void> markWalkthroughSeen({required bool isCollector}) => _persist(
        isCollector
            ? state.copyWith(collectorWalkthroughSeen: true)
            : state.copyWith(customerWalkthroughSeen: true),
      );

  Future<void> setBookingUpdates(bool value) =>
      _persist(state.copyWith(bookingUpdates: value));

  Future<void> setPickupReminders(bool value) =>
      _persist(state.copyWith(pickupReminders: value));

  Future<void> setPriceAlerts(bool value) =>
      _persist(state.copyWith(priceAlerts: value));
}

ThemeMode themeModeFor(AppThemePreference preference) => switch (preference) {
      AppThemePreference.system => ThemeMode.system,
      AppThemePreference.light => ThemeMode.light,
      AppThemePreference.dark => ThemeMode.dark,
    };
