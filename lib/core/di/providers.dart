import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/supabase/supabase_auth_repository.dart';
import '../../data/supabase/supabase_catalog_repository.dart';
import '../../data/supabase/supabase_collector_repository.dart';
import '../../data/supabase/supabase_customer_booking_repository.dart';
import '../../data/supabase/supabase_profile_repository.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/repositories/catalog_repository.dart';
import '../../domain/repositories/collector_repository.dart';
import '../../domain/repositories/customer_booking_repository.dart';
import '../../domain/repositories/profile_repository.dart';

export '../../features/auth/application/auth_controller.dart'
    show
        AuthController,
        authActionProvider,
        authControllerProvider,
        currentProfileProvider;

/// The single Supabase client. Only repositories and auth need this directly.
final supabaseClientProvider =
    Provider<SupabaseClient>((ref) => Supabase.instance.client);

final authRepositoryProvider = Provider<AuthRepository>(
    (ref) => SupabaseAuthRepository(ref.watch(supabaseClientProvider)));

final catalogRepositoryProvider = Provider<CatalogRepository>(
    (ref) => SupabaseCatalogRepository(ref.watch(supabaseClientProvider)));

final customerBookingRepositoryProvider = Provider<CustomerBookingRepository>(
    (ref) =>
        SupabaseCustomerBookingRepository(ref.watch(supabaseClientProvider)));

final collectorRepositoryProvider = Provider<CollectorRepository>(
    (ref) => SupabaseCollectorRepository(ref.watch(supabaseClientProvider)));

final profileRepositoryProvider = Provider<ProfileRepository>(
    (ref) => SupabaseProfileRepository(ref.watch(supabaseClientProvider)));

/// Emits the current signed-in user id immediately, then follows auth events.
final authSessionProvider = StreamProvider<String?>((ref) async* {
  final auth = ref.watch(authRepositoryProvider);
  yield auth.currentUserId;
  yield* auth.userIdChanges;
});
