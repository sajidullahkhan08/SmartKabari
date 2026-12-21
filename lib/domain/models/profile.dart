import '../enums.dart';

class Profile {
  const Profile({
    required this.id,
    required this.fullName,
    required this.phone,
    required this.city,
    required this.role,
    required this.accountStatus,
    this.area,
    this.statusReason,
    this.statusUpdatedAt,
    this.approvedAt,
    this.deletionRequestedAt,
    this.createdAt,
  });

  final String id, fullName, phone, city;
  final String? area;
  final UserRole role;
  final AccountStatus accountStatus;

  /// Admin's reason for the current approved/suspended state, when present.
  final String? statusReason;

  /// When the account status last changed through an admin review.
  final DateTime? statusUpdatedAt;

  /// When a Kabariwala account was first approved.
  final DateTime? approvedAt;

  /// Set when the signed-in user asked for their account to be deleted.
  final DateTime? deletionRequestedAt;

  /// When the profile was created (member since).
  final DateTime? createdAt;

  bool get isApproved => accountStatus == AccountStatus.active;

  factory Profile.fromMap(Map<String, dynamic> m) => Profile(
        id: m['id'] as String,
        fullName: m['full_name'] as String,
        phone: m['phone'] as String,
        city: m['city'] as String,
        area: m['area'] as String?,
        role: UserRole.fromWire(m['role'] as String),
        accountStatus: AccountStatus.fromWire(m['account_status'] as String),
        statusReason: m['status_reason'] as String?,
        statusUpdatedAt: _parseDate(m['status_updated_at']),
        approvedAt: _parseDate(m['approved_at']),
        deletionRequestedAt: _parseDate(m['deletion_requested_at']),
        createdAt: _parseDate(m['created_at']),
      );
}

DateTime? _parseDate(Object? value) =>
    value is String ? DateTime.tryParse(value) : null;
