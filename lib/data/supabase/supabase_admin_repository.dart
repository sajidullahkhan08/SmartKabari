import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/enums.dart';
import '../../domain/models/admin_models.dart';
import '../../domain/repositories/admin_repository.dart';
import 'error_mapper.dart';

class SupabaseAdminRepository implements AdminRepository {
  SupabaseAdminRepository(this._client);
  final SupabaseClient _client;

  @override
  Future<bool> isAdmin() async {
    try {
      return (await _client.rpc('is_admin')) == true;
    } catch (error) {
      throw mapError(error);
    }
  }

  @override
  Future<List<AdminCollector>> listCollectors({AccountStatus? status}) async {
    try {
      final result = await _client.rpc(
        'admin_list_collectors',
        params: {'p_status': status?.name},
      );
      final rows = result as List<dynamic>? ?? const [];
      return [
        for (final row in rows)
          AdminCollector.fromMap(Map<String, dynamic>.from(row as Map)),
      ];
    } catch (error) {
      throw mapError(error);
    }
  }

  @override
  Future<void> reviewCollector({
    required String collectorId,
    required AdminReviewAction action,
    required String reason,
  }) async {
    try {
      await _client.rpc('admin_review_collector', params: {
        'p_collector_id': collectorId,
        'p_action': action.wire,
        'p_reason': reason.trim(),
      });
    } catch (error) {
      throw mapError(error);
    }
  }

  @override
  Future<List<AdminAuditEntry>> fetchAuditLog({int limit = 50}) async {
    try {
      final result = await _client.rpc(
        'admin_list_audit',
        params: {'p_limit': limit},
      );
      final rows = result as List<dynamic>? ?? const [];
      return [
        for (final row in rows)
          AdminAuditEntry.fromMap(Map<String, dynamic>.from(row as Map)),
      ];
    } catch (error) {
      throw mapError(error);
    }
  }
}
