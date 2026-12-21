import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/inputs/booking_item_input.dart';

/// Keeps an in-progress estimate on the device so customers can leave and
/// come back without losing the materials and weights they entered.
abstract interface class EstimateDraftStore {
  Future<List<BookingItemInput>> load();
  Future<void> save(List<BookingItemInput> items);
  Future<void> clear();
}

class SharedPreferencesEstimateDraftStore implements EstimateDraftStore {
  static const draftKey = 'sk.estimate.draft';

  @override
  Future<List<BookingItemInput>> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(draftKey);
      if (raw == null || raw.isEmpty) return const [];
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      final items = <BookingItemInput>[];
      for (final entry in decoded) {
        if (entry is! Map) continue;
        final id = entry['materialId'];
        final grams = entry['grams'];
        if (id is String && grams is num) {
          items.add(
            BookingItemInput(materialId: id, grams: grams.toInt()),
          );
        }
      }
      return items;
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<void> save(List<BookingItemInput> items) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (items.isEmpty) {
        await prefs.remove(draftKey);
        return;
      }
      await prefs.setString(
        draftKey,
        jsonEncode([
          for (final item in items)
            {'materialId': item.materialId, 'grams': item.grams},
        ]),
      );
    } catch (_) {
      // Draft retention is best effort; the live state stays in memory.
    }
  }

  @override
  Future<void> clear() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(draftKey);
    } catch (_) {
      // Best effort only.
    }
  }
}
