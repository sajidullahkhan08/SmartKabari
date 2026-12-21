import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/local/estimate_draft_store.dart';
import '../../data/local/shared_preferences_settings_repository.dart';
import '../../data/supabase/supabase_admin_repository.dart';
import '../../data/supabase/supabase_auth_repository.dart';
import '../../data/supabase/supabase_catalog_repository.dart';
import '../../data/supabase/supabase_collector_repository.dart';
import '../../data/supabase/supabase_customer_booking_repository.dart';
import '../../data/supabase/supabase_notification_repository.dart';
import '../../data/supabase/supabase_profile_repository.dart';
import '../../data/supabase/supabase_saved_address_repository.dart';
import '../../data/supabase/supabase_support_repository.dart';
import '../../domain/inputs/booking_item_input.dart';
import '../../domain/models/app_settings.dart';
import '../../domain/models/profile.dart';
import '../../domain/repositories/admin_repository.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/repositories/catalog_repository.dart';
import '../../domain/repositories/collector_repository.dart';
import '../../domain/repositories/customer_booking_repository.dart';
import '../../domain/repositories/notification_repository.dart';
import '../../domain/repositories/profile_repository.dart';
import '../../domain/repositories/saved_address_repository.dart';
import '../../domain/repositories/settings_repository.dart';
import '../../domain/repositories/support_repository.dart';
import '../connectivity/connectivity_bus.dart';

export '../../features/auth/application/auth_controller.dart'
    show
        AuthController,
        SignUpFailed,
        SignUpNeedsVerification,
        SignUpResult,
        SignUpSignedIn,
        authActionProvider,
        authControllerProvider,
        currentProfileProvider,
        emailOtpEnabledProvider,
        passwordRecoveryActiveProvider;
export '../../features/settings/application/settings_controller.dart'
    show SettingsController, settingsControllerProvider, themeModeFor;

/// The single Supabase client. Only repositories and auth need this directly.
final supabaseClientProvider =
    Provider<SupabaseClient>((ref) => Supabase.instance.client);

final authRepositoryProvider = Provider<AuthRepository>(
    (ref) => SupabaseAuthRepository(ref.watch(supabaseClientProvider)));

final adminRepositoryProvider = Provider<AdminRepository>(
    (ref) => SupabaseAdminRepository(ref.watch(supabaseClientProvider)));

final catalogRepositoryProvider = Provider<CatalogRepository>(
    (ref) => SupabaseCatalogRepository(ref.watch(supabaseClientProvider)));

final customerBookingRepositoryProvider = Provider<CustomerBookingRepository>(
    (ref) =>
        SupabaseCustomerBookingRepository(ref.watch(supabaseClientProvider)));

final collectorRepositoryProvider = Provider<CollectorRepository>(
    (ref) => SupabaseCollectorRepository(ref.watch(supabaseClientProvider)));

final profileRepositoryProvider = Provider<ProfileRepository>(
    (ref) => SupabaseProfileRepository(ref.watch(supabaseClientProvider)));

final notificationRepositoryProvider = Provider<NotificationRepository>(
    (ref) => SupabaseNotificationRepository(ref.watch(supabaseClientProvider)));

final savedAddressRepositoryProvider = Provider<SavedAddressRepository>(
    (ref) => SupabaseSavedAddressRepository(ref.watch(supabaseClientProvider)));

final supportRepositoryProvider = Provider<SupportRepository>(
    (ref) => SupabaseSupportRepository(ref.watch(supabaseClientProvider)));

final settingsRepositoryProvider = Provider<SettingsRepository>(
    (ref) => SharedPreferencesSettingsRepository());

final estimateDraftStoreProvider = Provider<EstimateDraftStore>(
    (ref) => SharedPreferencesEstimateDraftStore());

/// Optional preloaded settings (production loads them before `runApp`).
final initialSettingsProvider = Provider<AppSettings?>((ref) => null);

/// Optional preloaded estimate draft (production loads it before `runApp`).
/// Null means no draft was preloaded, so the estimate starts empty.
final initialEstimateDraftProvider =
    Provider<List<BookingItemInput>?>((ref) => null);

/// Fires when connectivity returns after being offline, so root providers can
/// refresh automatically.
class ReconnectSignal extends ChangeNotifier {
  ReconnectSignal() {
    ConnectivityBus.instance.epoch.addListener(_onEpoch);
  }

  void _onEpoch() => notifyListeners();

  @override
  void dispose() {
    ConnectivityBus.instance.epoch.removeListener(_onEpoch);
    super.dispose();
  }
}

final reconnectSignalProvider =
    ChangeNotifierProvider<ReconnectSignal>((ref) => ReconnectSignal());

/// Emits the current signed-in user id immediately, then follows auth events.
final authSessionProvider = StreamProvider<String?>((ref) async* {
  final auth = ref.watch(authRepositoryProvider);
  yield auth.currentUserId;
  yield* auth.userIdChanges;
});

/// Server-checked admin flag for the session. Never cached across sign-out:
/// it rebuilds whenever the signed-in user changes.
final adminStatusProvider = FutureProvider<bool>((ref) async {
  final userId = await ref.watch(authSessionProvider.future);
  if (userId == null) return false;
  try {
    return await ref.watch(adminRepositoryProvider).isAdmin();
  } catch (_) {
    // Fail closed: the console stays hidden and server RPCs still enforce.
    return false;
  }
});

/// Emits whenever Supabase exchanges a password-recovery link. The app
/// switches to the set-new-password screen when this fires.
final passwordRecoveryEventsProvider = StreamProvider<void>(
    (ref) => ref.watch(authRepositoryProvider).passwordRecoveryEvents);

/// Owner-scoped Realtime stream of the signed-in profile. Used by the
/// pending screen to auto-detect admin approval.
final myProfileStreamProvider = StreamProvider<Profile?>((ref) {
  final userId = ref.watch(authSessionProvider).valueOrNull;
  if (userId == null) return const Stream<Profile?>.empty();
  return ref.watch(profileRepositoryProvider).watchMyProfile();
});
