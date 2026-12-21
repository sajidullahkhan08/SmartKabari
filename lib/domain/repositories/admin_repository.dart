import '../models/admin_models.dart';
import '../enums.dart';

/// Admin review contract. Every method is backed by an admin-only RPC; the
/// app never reads or writes the admin tables directly.
abstract interface class AdminRepository {
  /// Server-side authorization check used only to reveal/guard the console.
  Future<bool> isAdmin();

  /// Lists collector accounts, optionally filtered by account status.
  Future<List<AdminCollector>> listCollectors({AccountStatus? status});

  /// Applies a review action with a mandatory reason and writes an audit row.
  Future<void> reviewCollector({
    required String collectorId,
    required AdminReviewAction action,
    required String reason,
  });

  /// Returns the most recent admin review audit entries.
  Future<List<AdminAuditEntry>> fetchAuditLog({int limit = 50});
}
