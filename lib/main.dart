import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/config/env.dart';
import 'core/di/providers.dart';
import 'data/local/estimate_draft_store.dart';
import 'data/local/shared_preferences_settings_repository.dart';
import 'domain/inputs/booking_item_input.dart';
import 'domain/models/app_settings.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!Env.isConfigured) {
    runApp(const ConfigurationErrorApp());
    return;
  }
  await Supabase.initialize(
    url: Env.supabaseUrl,
    publishableKey: Env.supabaseKey,
    authOptions: const FlutterAuthClientOptions(
      authFlowType: AuthFlowType.pkce,
      // Exchanges smartkabari://auth-callback links (and handles manual
      // copy/paste OTP via verifyOTP as the primary path).
      detectSessionInUri: true,
    ),
  );
  AppSettings settings = AppSettings.fallback;
  try {
    settings = await SharedPreferencesSettingsRepository().load();
  } catch (_) {
    // Keep the safe fallback when local storage cannot be read.
  }
  var draft = const <BookingItemInput>[];
  try {
    draft = await SharedPreferencesEstimateDraftStore().load();
  } catch (_) {
    // Keep an empty draft when local storage cannot be read.
  }
  runApp(
    ProviderScope(
      overrides: [
        initialSettingsProvider.overrideWithValue(settings),
        initialEstimateDraftProvider.overrideWithValue(draft),
      ],
      child: const SmartKabariApp(),
    ),
  );
}

class ConfigurationErrorApp extends StatelessWidget {
  const ConfigurationErrorApp({super.key});
  @override
  Widget build(BuildContext c) => const MaterialApp(
      home: Scaffold(
          body: Center(
              child: Text(
                  'Configuration is missing. Run with --dart-define-from-file=config/dev.json.'))));
}
