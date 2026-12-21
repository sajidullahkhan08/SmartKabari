import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/models/support_request.dart';
import '../../domain/repositories/support_repository.dart';
import 'error_mapper.dart';
import 'supabase_mappers.dart';

class SupabaseSupportRepository implements SupportRepository {
  SupabaseSupportRepository(this._client);
  final SupabaseClient _client;

  String get _uid => _client.auth.currentUser!.id;

  @override
  Future<String> createRequest({
    required String category,
    required String subject,
    required String message,
  }) async {
    try {
      return (await _client.rpc('create_support_request', params: {
        'p_category': category,
        'p_subject': subject,
        'p_message': message,
      })) as String;
    } catch (e) {
      throw mapError(e);
    }
  }

  @override
  Future<List<SupportRequest>> fetchMyRequests() async {
    try {
      final rows = asMaps(await _client
          .from('support_requests')
          .select(
              'id, category, subject, message, status, admin_note, created_at')
          .eq('user_id', _uid)
          .order('created_at', ascending: false)
          .limit(50));
      return rows.map(SupportRequest.fromMap).toList();
    } catch (e) {
      throw mapError(e);
    }
  }

  @override
  Future<String> requestAccountDeletion(String reason) async {
    try {
      return (await _client.rpc('request_account_deletion', params: {
        'p_reason': reason,
      })) as String;
    } catch (e) {
      throw mapError(e);
    }
  }

  @override
  Future<void> cancelAccountDeletion() async {
    try {
      await _client.rpc('cancel_account_deletion');
    } catch (e) {
      throw mapError(e);
    }
  }
}
