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
    this.avatarPath,
    this.avatarUpdatedAt,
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

  /// Object key inside the private `avatars` bucket. Null means the UI shows
  /// initials instead of a photo.
  final String? avatarPath;

  /// When the avatar was last changed.
  final DateTime? avatarUpdatedAt;

  static const Object _unset = Object();

  bool get isApproved => accountStatus == AccountStatus.active;

  Profile copyWith({
    String? fullName,
    String? phone,
    String? city,
    Object? area = _unset,
    UserRole? role,
    AccountStatus? accountStatus,
    Object? statusReason = _unset,
    Object? statusUpdatedAt = _unset,
    Object? approvedAt = _unset,
    Object? deletionRequestedAt = _unset,
    Object? createdAt = _unset,
    Object? avatarPath = _unset,
    Object? avatarUpdatedAt = _unset,
  }) =>
      Profile(
        id: id,
        fullName: fullName ?? this.fullName,
        phone: phone ?? this.phone,
        city: city ?? this.city,
        area: identical(area, _unset) ? this.area : area as String?,
        role: role ?? this.role,
        accountStatus: accountStatus ?? this.accountStatus,
        statusReason: identical(statusReason, _unset)
            ? this.statusReason
            : statusReason as String?,
        statusUpdatedAt: identical(statusUpdatedAt, _unset)
            ? this.statusUpdatedAt
            : statusUpdatedAt as DateTime?,
        approvedAt: identical(approvedAt, _unset)
            ? this.approvedAt
            : approvedAt as DateTime?,
        deletionRequestedAt: identical(deletionRequestedAt, _unset)
            ? this.deletionRequestedAt
            : deletionRequestedAt as DateTime?,
        createdAt: identical(createdAt, _unset)
            ? this.createdAt
            : createdAt as DateTime?,
        avatarPath: identical(avatarPath, _unset)
            ? this.avatarPath
            : avatarPath as String?,
        avatarUpdatedAt: identical(avatarUpdatedAt, _unset)
            ? this.avatarUpdatedAt
            : avatarUpdatedAt as DateTime?,
      );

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
        avatarPath: m['avatar_path'] as String?,
        avatarUpdatedAt: _parseDate(m['avatar_updated_at']),
      );
}

DateTime? _parseDate(Object? value) =>
    value is String ? DateTime.tryParse(value) : null;
