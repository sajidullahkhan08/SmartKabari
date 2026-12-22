import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/models/profile.dart';
import '../../domain/repositories/profile_repository.dart';
import 'error_mapper.dart';
import 'supabase_mappers.dart';

class SupabaseProfileRepository implements ProfileRepository {
  SupabaseProfileRepository(this._client);
  final SupabaseClient _client;
  static const _avatarBucket = 'avatars';
  static const _avatarUrlExpirySeconds = 3600;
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
  Future<void> uploadAvatar({
    required Uint8List bytes,
    required String contentType,
  }) async {
    final uid = _id;
    final path = '$uid/avatar-${DateTime.now().millisecondsSinceEpoch}.jpg';

    String? previous;
    try {
      previous = (await fetchMyProfile()).avatarPath;
    } catch (_) {
      previous = null;
    }

    try {
      await _client.storage.from(_avatarBucket).uploadBinary(
            path,
            bytes,
            fileOptions: FileOptions(
              contentType: contentType,
              cacheControl: '3600',
              upsert: false,
            ),
          );
    } catch (e) {
      throw mapError(e);
    }

    try {
      await _client.rpc('set_my_avatar', params: {'p_path': path});
    } catch (e) {
      // Roll back the uploaded object so no orphan is left behind.
      try {
        await _client.storage.from(_avatarBucket).remove([path]);
      } catch (_) {
        // Best effort only; the profile still points at the old picture.
      }
      throw mapError(e);
    }

    if (previous != null && previous.isNotEmpty && previous != path) {
      try {
        await _client.storage.from(_avatarBucket).remove([previous]);
      } catch (_) {
        // Best effort cleanup of the replaced picture.
      }
    }
  }

  @override
  Future<void> removeAvatar() async {
    String? previous;
    try {
      previous = (await fetchMyProfile()).avatarPath;
    } catch (_) {
      previous = null;
    }

    try {
      await _client.rpc('clear_my_avatar');
    } catch (e) {
      throw mapError(e);
    }

    if (previous != null && previous.isNotEmpty) {
      try {
        await _client.storage.from(_avatarBucket).remove([previous]);
      } catch (_) {
        // Best effort cleanup; the profile no longer references the object.
      }
    }
  }

  @override
  Future<String?> avatarUrl(String path) async {
    if (path.isEmpty) return null;
    try {
      return await _client.storage
          .from(_avatarBucket)
          .createSignedUrl(path, _avatarUrlExpirySeconds);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> signOut() => _client.auth.signOut();
}
