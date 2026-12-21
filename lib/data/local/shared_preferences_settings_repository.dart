import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/app_settings.dart';
import '../../domain/repositories/settings_repository.dart';

/// Persists the small set of on-device preferences.
///
/// Storage failures (for example in widget tests or a locked profile) fall
/// back to [AppSettings.fallback] so navigation never hangs on local I/O.
class SharedPreferencesSettingsRepository implements SettingsRepository {
  static const themeKey = 'sk.theme';
  static const welcomeSeenKey = 'sk.welcome_seen';
  static const customerWalkthroughKey = 'sk.walkthrough.customer';
  static const collectorWalkthroughKey = 'sk.walkthrough.collector';
  static const bookingUpdatesKey = 'sk.notifications.booking_updates';
  static const pickupRemindersKey = 'sk.notifications.pickup_reminders';
  static const priceAlertsKey = 'sk.notifications.price_alerts';

  @override
  Future<AppSettings> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return AppSettings(
        themePreference: AppThemePreference.fromWire(prefs.getString(themeKey)),
        welcomeSeen: prefs.getBool(welcomeSeenKey) ?? false,
        customerWalkthroughSeen: prefs.getBool(customerWalkthroughKey) ?? false,
        collectorWalkthroughSeen:
            prefs.getBool(collectorWalkthroughKey) ?? false,
        bookingUpdates: prefs.getBool(bookingUpdatesKey) ?? true,
        pickupReminders: prefs.getBool(pickupRemindersKey) ?? true,
        priceAlerts: prefs.getBool(priceAlertsKey) ?? false,
      );
    } catch (_) {
      return AppSettings.fallback;
    }
  }

  @override
  Future<void> save(AppSettings settings) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(themeKey, settings.themePreference.wire);
      await prefs.setBool(welcomeSeenKey, settings.welcomeSeen);
      await prefs.setBool(
          customerWalkthroughKey, settings.customerWalkthroughSeen);
      await prefs.setBool(
          collectorWalkthroughKey, settings.collectorWalkthroughSeen);
      await prefs.setBool(bookingUpdatesKey, settings.bookingUpdates);
      await prefs.setBool(pickupRemindersKey, settings.pickupReminders);
      await prefs.setBool(priceAlertsKey, settings.priceAlerts);
    } catch (_) {
      // Best effort only; the in-memory controller state still applies.
    }
  }
}
