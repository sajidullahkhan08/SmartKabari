import '../models/profile.dart';

abstract interface class ProfileRepository {
  Future<Profile> fetchMyProfile();
  Future<Profile> updateMyProfile(
      {required String fullName,
      required String phone,
      required String city,
      String? area});
  Stream<Profile?> watchMyProfile();
  Future<void> signOut();
}
