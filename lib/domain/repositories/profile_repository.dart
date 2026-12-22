import 'dart:typed_data';

import '../models/profile.dart';

abstract interface class ProfileRepository {
  Future<Profile> fetchMyProfile();
  Future<Profile> updateMyProfile(
      {required String fullName,
      required String phone,
      required String city,
      String? area});
  Stream<Profile?> watchMyProfile();

  /// Uploads a new profile picture for the signed-in user and records it on
  /// their profile. Replaces the previous picture when present.
  Future<void> uploadAvatar({
    required Uint8List bytes,
    required String contentType,
  });

  /// Clears the signed-in user's profile picture and deletes the stored
  /// object (best effort).
  Future<void> removeAvatar();

  /// Short-lived signed URL for an avatar object key, or null when it cannot
  /// be resolved (the UI falls back to initials).
  Future<String?> avatarUrl(String path);

  Future<void> signOut();
}
