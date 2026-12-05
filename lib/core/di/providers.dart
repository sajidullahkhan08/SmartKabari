import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/models/profile.dart';
import '../../domain/repositories/catalog_repository.dart';
import '../../domain/repositories/collector_repository.dart';
import '../../domain/repositories/customer_booking_repository.dart';
import '../../domain/repositories/profile_repository.dart';

final supabaseClientProvider =
    Provider<Object>((_) => throw UnimplementedError());
final catalogRepositoryProvider =
    Provider<CatalogRepository>((_) => throw UnimplementedError());
final customerBookingRepositoryProvider =
    Provider<CustomerBookingRepository>((_) => throw UnimplementedError());
final collectorRepositoryProvider =
    Provider<CollectorRepository>((_) => throw UnimplementedError());
final profileRepositoryProvider =
    Provider<ProfileRepository>((_) => throw UnimplementedError());
final currentProfileProvider =
    Provider<AsyncValue<Profile?>>((_) => const AsyncData(null));
