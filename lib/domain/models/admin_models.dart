import '../enums.dart';

/// Review transitions available to an admin.
enum AdminReviewAction {
  approve,
  reject,
  suspend,
  reactivate;

  String get wire => name;

  String get label => switch (this) {
        approve => 'Approve',
        reject => 'Reject',
        suspend => 'Suspend',
        reactivate => 'Reactivate',
      };

  String get pastTense => switch (this) {
        approve => 'approved',
        reject => 'rejected',
        suspend => 'suspended',
        reactivate => 'reactivated',
      };

  static AdminReviewAction fromWire(String value) => switch (value) {
        'approve' => approve,
        'reject' => reject,
        'suspend' => suspend,
        'reactivate' => reactivate,
        _ => throw FormatException('Unknown admin action: $value'),
      };
}

/// A collector account as shown in the admin review console.
class AdminCollector {
  const AdminCollector({
    required this.id,
    required this.fullName,
    required this.email,
    required this.phone,
    required this.city,
    required this.accountStatus,
    required this.emailVerified,
    required this.createdAt,
    this.area,
    this.approvedAt,
    this.approvedBy,
    this.statusReason,
    this.statusUpdatedAt,
  });

  final String id;
  final String fullName;
  final String email;
  final String phone;
  final String city;
  final String? area;
  final AccountStatus accountStatus;
  final bool emailVerified;
  final DateTime createdAt;
  final DateTime? approvedAt;
  final String? approvedBy;
  final String? statusReason;
  final DateTime? statusUpdatedAt;

  factory AdminCollector.fromMap(Map<String, dynamic> map) => AdminCollector(
        id: map['id'] as String,
        fullName: map['full_name'] as String? ?? '',
        email: map['email'] as String? ?? '',
        phone: map['phone'] as String? ?? '',
        city: map['city'] as String? ?? '',
        area: map['area'] as String?,
        accountStatus: AccountStatus.fromWire(
            map['account_status'] as String? ?? 'pending'),
        emailVerified: map['email_verified'] as bool? ?? false,
        createdAt: _date(map['created_at']) ?? DateTime.now(),
        approvedAt: _date(map['approved_at']),
        approvedBy: map['approved_by'] as String?,
        statusReason: map['status_reason'] as String?,
        statusUpdatedAt: _date(map['status_updated_at']),
      );
}

/// One append-only audit row from [AdminRepository.fetchAuditLog].
class AdminAuditEntry {
  const AdminAuditEntry({
    required this.id,
    required this.adminId,
    required this.targetUserId,
    required this.action,
    required this.oldStatus,
    required this.newStatus,
    required this.reason,
    required this.createdAt,
    this.adminName,
    this.adminEmail,
    this.targetName,
    this.targetEmail,
  });

  final int id;
  final String adminId;
  final String? adminName;
  final String? adminEmail;
  final String targetUserId;
  final String? targetName;
  final String? targetEmail;
  final AdminReviewAction action;
  final AccountStatus oldStatus;
  final AccountStatus newStatus;
  final String reason;
  final DateTime createdAt;

  String get adminLabel {
    final name = adminName?.trim();
    final email = adminEmail?.trim();
    if (name != null && name.isNotEmpty) return name;
    if (email != null && email.isNotEmpty) return email;
    return 'Admin';
  }

  String get targetLabel {
    final name = targetName?.trim();
    final email = targetEmail?.trim();
    if (name != null && name.isNotEmpty) return name;
    if (email != null && email.isNotEmpty) return email;
    return 'Kabariwala';
  }

  factory AdminAuditEntry.fromMap(Map<String, dynamic> map) => AdminAuditEntry(
        id: (map['id'] as num).toInt(),
        adminId: map['admin_id'] as String,
        adminName: map['admin_name'] as String?,
        adminEmail: map['admin_email'] as String?,
        targetUserId: map['target_user_id'] as String,
        targetName: map['target_name'] as String?,
        targetEmail: map['target_email'] as String?,
        action: AdminReviewAction.fromWire(map['action'] as String),
        oldStatus:
            AccountStatus.fromWire(map['old_status'] as String? ?? 'pending'),
        newStatus:
            AccountStatus.fromWire(map['new_status'] as String? ?? 'pending'),
        reason: map['reason'] as String? ?? '',
        createdAt: _date(map['created_at']) ?? DateTime.now(),
      );
}

DateTime? _date(Object? value) {
  if (value is String) return DateTime.tryParse(value);
  return null;
}
