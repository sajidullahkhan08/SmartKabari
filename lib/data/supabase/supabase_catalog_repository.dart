import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/models/material.dart';
import '../../domain/repositories/catalog_repository.dart';
import 'error_mapper.dart';
import 'supabase_mappers.dart';

class SupabaseCatalogRepository implements CatalogRepository {
  SupabaseCatalogRepository(this._client);
  final SupabaseClient _client;
  @override
  Future<List<Material>> fetchMaterials() async {
    try {
      final rows = await _client
          .from('material_current_prices')
          .select()
          .order('sort_order');
      return asMaps(rows).map(Material.fromMap).toList();
    } catch (e) {
      throw mapError(e);
    }
  }

  @override
  Future<Material> fetchMaterial(String id) async {
    try {
      return Material.fromMap(asMap(await _client
          .from('material_current_prices')
          .select()
          .eq('id', id)
          .single()));
    } catch (e) {
      throw mapError(e);
    }
  }
}
