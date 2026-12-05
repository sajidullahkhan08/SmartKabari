import '../enums.dart';

class Profile {
  const Profile(
      {required this.id,
      required this.fullName,
      required this.phone,
      required this.city,
      required this.role,
      required this.accountStatus,
      this.area});
  final String id, fullName, phone, city;
  final String? area;
  final UserRole role;
  final AccountStatus accountStatus;
  factory Profile.fromMap(Map<String, dynamic> m) => Profile(
      id: m['id'] as String,
      fullName: m['full_name'] as String,
      phone: m['phone'] as String,
      city: m['city'] as String,
      area: m['area'] as String?,
      role: UserRole.fromWire(m['role'] as String),
      accountStatus: AccountStatus.fromWire(m['account_status'] as String));
}
