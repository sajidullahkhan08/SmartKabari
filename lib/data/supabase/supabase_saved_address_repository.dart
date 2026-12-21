import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/models/saved_address.dart';
import '../../domain/repositories/saved_address_repository.dart';
import 'error_mapper.dart';
import 'supabase_mappers.dart';

class SupabaseSavedAddressRepository implements SavedAddressRepository {
  SupabaseSavedAddressRepository(this._client);
  final SupabaseClient _client;

  String get _uid => _client.auth.currentUser!.id;

  @override
  Future<List<SavedAddress>> fetchMyAddresses() async {
    try {
      final rows = asMaps(await _client
          .from('saved_addresses')
          .select('id, label, address_line, area, city')
          .eq('customer_id', _uid)
          .order('created_at', ascending: false));
      return rows.map(SavedAddress.fromMap).toList();
    } catch (e) {
      throw mapError(e);
    }
  }

  @override
  Future<String> saveAddress({
    String? id,
    required String label,
    required String addressLine,
    required String area,
    String city = 'Islamabad',
  }) async {
    try {
      return (await _client.rpc('save_saved_address', params: {
        'p_label': label,
        'p_address_line': addressLine,
        'p_area': area,
        'p_city': city,
        'p_address_id': id,
      })) as String;
    } catch (e) {
      throw mapError(e);
    }
  }

  @override
  Future<void> deleteAddress(String id) async {
    try {
      await _client.rpc('delete_saved_address', params: {
        'p_address_id': id,
      });
    } catch (e) {
      throw mapError(e);
    }
  }
}
