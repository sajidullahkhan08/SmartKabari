import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/pricing/estimate.dart';
import '../../../core/validators/validators.dart';
import '../../../domain/inputs/booking_item_input.dart';
import '../../../domain/models/material.dart';

class EstimateLine {
  const EstimateLine({required this.material, required this.grams});

  final Material material;
  final int grams;

  EstimateLine copyWith({int? grams}) =>
      EstimateLine(material: material, grams: grams ?? this.grams);

  BookingItemInput get input =>
      BookingItemInput(materialId: material.id, grams: grams);

  bool get isValid => Validators.grams(grams);
}

class EstimateState {
  const EstimateState({
    this.materials = const [],
    this.lines = const [],
  });

  static const maxLines = 8;

  /// All materials fetched for the picker; never written anywhere.
  final List<Material> materials;
  final List<EstimateLine> lines;

  bool get isEmpty => lines.isEmpty;

  bool get isValid => lines.isNotEmpty && lines.every((line) => line.isValid);

  bool get canContinue => isValid && lines.length <= maxLines;

  List<BookingItemInput> get items => [for (final line in lines) line.input];

  int get totalPaisa {
    final prices = {
      for (final line in lines) line.material.id: line.material.pricePerKgPaisa,
    };
    return Pricing.totalPaisa(items, prices);
  }

  EstimateState copyWith({
    List<Material>? materials,
    List<EstimateLine>? lines,
  }) =>
      EstimateState(
        materials: materials ?? this.materials,
        lines: lines ?? this.lines,
      );
}

/// Local-only estimate state. No repository write is ever made from here.
final estimateControllerProvider = AsyncNotifierProvider.autoDispose
    .family<EstimateController, EstimateState, List<BookingItemInput>?>(
  EstimateController.new,
);

class EstimateController extends AutoDisposeFamilyAsyncNotifier<EstimateState,
    List<BookingItemInput>?> {
  @override
  Future<EstimateState> build(List<BookingItemInput>? initialItems) async {
    final materials =
        await ref.read(catalogRepositoryProvider).fetchMaterials();
    final byId = {for (final material in materials) material.id: material};
    final lines = <EstimateLine>[];
    final seen = <String>{};

    var source = initialItems;
    if (source == null || source.isEmpty) {
      source = ref.read(initialEstimateDraftProvider);
    }

    for (final item in source ?? const <BookingItemInput>[]) {
      final material = byId[item.materialId];
      if (material == null || !seen.add(material.id)) continue;
      if (lines.length >= EstimateState.maxLines) break;
      lines.add(EstimateLine(material: material, grams: item.grams));
    }

    return EstimateState(
      materials: List.unmodifiable(materials),
      lines: List.unmodifiable(lines),
    );
  }

  EstimateState? get _current => state.valueOrNull;

  void _saveDraft(List<EstimateLine> lines) {
    final items = [for (final line in lines) line.input];
    // Fire and forget: the store swallows storage failures.
    ref.read(estimateDraftStoreProvider).save(items).catchError((_) {});
  }

  bool addMaterial(Material material) {
    final current = _current;
    if (current == null) return false;
    if (current.lines.length >= EstimateState.maxLines) return false;
    if (current.lines.any((line) => line.material.id == material.id)) {
      return false;
    }
    final lines = [
      ...current.lines,
      EstimateLine(material: material, grams: 1000),
    ];
    state = AsyncData(current.copyWith(lines: lines));
    _saveDraft(lines);
    return true;
  }

  void removeLine(String materialId) {
    final current = _current;
    if (current == null) return;
    final lines = [
      for (final line in current.lines)
        if (line.material.id != materialId) line,
    ];
    state = AsyncData(current.copyWith(lines: lines));
    _saveDraft(lines);
  }

  void setGrams(String materialId, int grams) {
    final current = _current;
    if (current == null) return;
    final index =
        current.lines.indexWhere((line) => line.material.id == materialId);
    if (index < 0 || current.lines[index].grams == grams) return;
    final next = [...current.lines];
    next[index] = next[index].copyWith(grams: grams);
    state = AsyncData(current.copyWith(lines: next));
    _saveDraft(next);
  }

  Future<void> clearDraft() async {
    final current = _current;
    if (current != null) {
      state = AsyncData(current.copyWith(lines: const []));
    }
    try {
      await ref.read(estimateDraftStoreProvider).clear();
    } catch (_) {
      // Best effort only.
    }
  }
}
