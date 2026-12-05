import '../models/material.dart';

abstract interface class CatalogRepository {
  Future<List<Material>> fetchMaterials();
  Future<Material> fetchMaterial(String materialId);
}
