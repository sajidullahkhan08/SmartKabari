import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/models/profile.dart';
import '../../domain/repositories/profile_repository.dart';
import 'error_mapper.dart';
import 'supabase_mappers.dart';

class SupabaseProfileRepository implements ProfileRepository {
  SupabaseProfileRepository(this._client);
  final SupabaseClient _client;
  String get _id => _client.auth.currentUser!.id;
  @override
  Future<Profile> fetchMyProfile() async {
    try {
      return Profile.fromMap(asMap(
          await _client.from('profiles').select().eq('id', _id).single()));
    } catch (e) {
      throw mapError(e);
    }
  }

  @override
  Future<Profile> updateMyProfile(
      {required String fullName,
      required String phone,
      required String city,
      String? area}) async {
    try {
      await _client.rpc('update_my_profile', params: {
        'p_full_name': fullName,
        'p_phone': phone,
        'p_city': city,
        'p_area': area ?? ''
      });
      return await fetchMyProfile();
    } catch (e) {
      throw mapError(e);
    }
  }

  @override
  Stream<Profile?> watchMyProfile() => _client
      .from('profiles')
      .stream(primaryKey: ['id'])
      .eq('id', _id)
      .map((rows) => rows.isEmpty ? null : Profile.fromMap(asMap(rows.first)));
  @override
  Future<void> signOut() => _client.auth.signOut();
}
