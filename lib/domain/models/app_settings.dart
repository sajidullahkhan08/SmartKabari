enum AppThemePreference {
  system,
  light,
  dark;

  String get wire => name;

  static AppThemePreference fromWire(String? value) => switch (value) {
        'light' => light,
        'dark' => dark,
        _ => system,
      };
}

class AppSettings {
  const AppSettings({
    this.themePreference = AppThemePreference.system,
    this.welcomeSeen = false,
    this.customerWalkthroughSeen = false,
    this.collectorWalkthroughSeen = false,
    this.bookingUpdates = true,
    this.pickupReminders = true,
    this.priceAlerts = false,
  });

  /// Test/offline fallback: keeps the pre-Phase-1 navigation contract when
  /// local storage is unavailable.
  static const fallback = AppSettings(
    welcomeSeen: true,
    customerWalkthroughSeen: true,
    collectorWalkthroughSeen: true,
    priceAlerts: false,
  );

  final AppThemePreference themePreference;
  final bool welcomeSeen;
  final bool customerWalkthroughSeen;
  final bool collectorWalkthroughSeen;
  final bool bookingUpdates;
  final bool pickupReminders;
  final bool priceAlerts;

  bool walkthroughSeenFor(bool isCollector) =>
      isCollector ? collectorWalkthroughSeen : customerWalkthroughSeen;

  AppSettings copyWith({
    AppThemePreference? themePreference,
    bool? welcomeSeen,
    bool? customerWalkthroughSeen,
    bool? collectorWalkthroughSeen,
    bool? bookingUpdates,
    bool? pickupReminders,
    bool? priceAlerts,
  }) =>
      AppSettings(
        themePreference: themePreference ?? this.themePreference,
        welcomeSeen: welcomeSeen ?? this.welcomeSeen,
        customerWalkthroughSeen:
            customerWalkthroughSeen ?? this.customerWalkthroughSeen,
        collectorWalkthroughSeen:
            collectorWalkthroughSeen ?? this.collectorWalkthroughSeen,
        bookingUpdates: bookingUpdates ?? this.bookingUpdates,
        pickupReminders: pickupReminders ?? this.pickupReminders,
        priceAlerts: priceAlerts ?? this.priceAlerts,
      );
}
