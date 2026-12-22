import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/error/app_failure.dart';
import '../../../core/validators/validators.dart';
import '../../../domain/enums.dart';
import '../../../domain/inputs/booking_item_input.dart';
import '../../../domain/inputs/create_booking_input.dart';
import '../../../domain/models/material.dart';
import '../../home/application/home_controller.dart';
import '../../pickups/application/pickups_controller.dart';

enum RequestField { address, area, date, slot, items }

class RequestFormState {
  const RequestFormState({
    this.address = '',
    this.area,
    this.date,
    this.slot,
    this.notes = '',
    this.items = const [],
    this.errors = const {},
    this.submitting = false,
    this.failure,
  });

  final String address;
  final String? area;
  final DateTime? date;
  final PickupSlot? slot;
  final String notes;
  final List<BookingItemInput> items;
  final Map<RequestField, String> errors;
  final bool submitting;
  final AppFailure? failure;

  RequestFormState copyWith({
    String? address,
    String? area,
    DateTime? date,
    PickupSlot? slot,
    String? notes,
    List<BookingItemInput>? items,
    Map<RequestField, String>? errors,
    bool? submitting,
    AppFailure? failure,
    bool clearFailure = false,
  }) =>
      RequestFormState(
        address: address ?? this.address,
        area: area ?? this.area,
        date: date ?? this.date,
        slot: slot ?? this.slot,
        notes: notes ?? this.notes,
        items: items ?? this.items,
        errors: errors ?? this.errors,
        submitting: submitting ?? this.submitting,
        failure: clearFailure ? null : (failure ?? this.failure),
      );
}

final requestFormControllerProvider = NotifierProvider.autoDispose
    .family<RequestFormController, RequestFormState, List<BookingItemInput>?>(
  RequestFormController.new,
);

class RequestFormController extends AutoDisposeFamilyNotifier<RequestFormState,
    List<BookingItemInput>?> {
  bool _disposed = false;

  @override
  RequestFormState build(List<BookingItemInput>? initialItems) {
    ref.onDispose(() => _disposed = true);
    return RequestFormState(
      items: List.unmodifiable(initialItems ?? const <BookingItemInput>[]),
    );
  }

  void _set(RequestFormState next) {
    if (_disposed || state.submitting) return;
    state = next;
  }

  Map<RequestField, String> _without(
    Map<RequestField, String> errors,
    RequestField field,
  ) {
    if (!errors.containsKey(field)) return errors;
    final next = Map<RequestField, String>.of(errors)..remove(field);
    return next;
  }

  void setAddress(String value) => _set(
        state.copyWith(
          address: value,
          errors: _without(state.errors, RequestField.address),
        ),
      );

  void setArea(String? value) {
    if (value == null) return;
    _set(
      state.copyWith(
        area: value,
        errors: _without(state.errors, RequestField.area),
      ),
    );
  }

  void setSchedule(DateTime date, PickupSlot slot) => _set(
        state.copyWith(
          date: date,
          slot: slot,
          errors: _without(
            _without(state.errors, RequestField.date),
            RequestField.slot,
          ),
        ),
      );

  void setNotes(String value) => _set(state.copyWith(notes: value));

  bool addMaterial(Material material) {
    final current = state;
    if (_disposed || current.submitting) return false;
    if (current.items.length >= 8) return false;
    if (current.items.any((item) => item.materialId == material.id)) {
      return false;
    }
    state = current.copyWith(
      items: [
        ...current.items,
        BookingItemInput(materialId: material.id, grams: 1000),
      ],
      errors: _without(current.errors, RequestField.items),
    );
    return true;
  }

  void removeMaterial(String materialId) => _set(
        state.copyWith(
          items: [
            for (final item in state.items)
              if (item.materialId != materialId) item,
          ],
          errors: _without(state.errors, RequestField.items),
        ),
      );

  void setGrams(String materialId, int grams) {
    final current = state;
    if (_disposed || current.submitting) return;
    final index =
        current.items.indexWhere((item) => item.materialId == materialId);
    if (index < 0 || current.items[index].grams == grams) return;
    final next = [...current.items];
    next[index] = BookingItemInput(materialId: materialId, grams: grams);
    state = current.copyWith(
      items: next,
      errors: _without(current.errors, RequestField.items),
    );
  }

  void clearFailure() {
    if (_disposed || state.submitting || state.failure == null) return;
    state = state.copyWith(clearFailure: true);
  }

  static bool _validDate(DateTime? date) {
    if (date == null) return false;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(date.year, date.month, date.day);
    final last = today.add(const Duration(days: 14));
    return !day.isBefore(today) && !day.isAfter(last);
  }

  bool _validItems(List<BookingItemInput> items) {
    final ids = items.map((item) => item.materialId).toSet();
    return items.isNotEmpty &&
        items.length <= 8 &&
        ids.length == items.length &&
        items.every((item) => Validators.grams(item.grams));
  }

  Map<RequestField, String> _withError(
    Map<RequestField, String> errors,
    RequestField field,
    String? message,
  ) {
    final next = Map<RequestField, String>.of(errors);
    if (message == null) {
      next.remove(field);
    } else {
      next[field] = message;
    }
    return next;
  }

  /// Blur validation for the address field.
  void validateAddress() {
    if (_disposed || state.submitting) return;
    final message = Validators.address(state.address)
        ? null
        : 'Enter the street address and house or shop number.';
    state = state.copyWith(
      errors: _withError(state.errors, RequestField.address, message),
    );
  }

  /// Blur validation for the area field.
  void validateArea() {
    if (_disposed || state.submitting) return;
    state = state.copyWith(
      errors: _withError(
        state.errors,
        RequestField.area,
        _areaError(state.area),
      ),
    );
  }

  String? _areaError(String? value) {
    if (value == null || value.trim().isEmpty) return 'Choose your area.';
    return Validators.areaError(value);
  }

  /// Blur validation for the date and time window.
  void validateSchedule() {
    if (_disposed || state.submitting) return;
    var errors = state.errors;
    errors = _withError(
      errors,
      RequestField.date,
      _validDate(state.date)
          ? null
          : 'Choose a pickup date within the next two weeks.',
    );
    errors = _withError(
      errors,
      RequestField.slot,
      state.slot == null ? 'Choose a time window.' : null,
    );
    state = state.copyWith(errors: errors);
  }

  /// Blur validation for the material rows.
  void validateItems() {
    if (_disposed || state.submitting) return;
    state = state.copyWith(
      errors: _withError(
        state.errors,
        RequestField.items,
        _validItems(state.items)
            ? null
            : 'Add at least one material with a valid weight.',
      ),
    );
  }

  bool validate() {
    if (_disposed) return false;
    final current = state;
    final errors = <RequestField, String>{};
    if (!Validators.address(current.address)) {
      errors[RequestField.address] =
          'Enter the street address and house or shop number.';
    }
    if (_areaError(current.area) case final areaError?) {
      errors[RequestField.area] = areaError;
    }
    if (!_validDate(current.date)) {
      errors[RequestField.date] =
          'Choose a pickup date within the next two weeks.';
    }
    if (current.slot == null) {
      errors[RequestField.slot] = 'Choose a time window.';
    }
    if (!_validItems(current.items)) {
      errors[RequestField.items] =
          'Add at least one material with a valid weight.';
    }
    state = current.copyWith(errors: errors);
    return errors.isEmpty;
  }

  /// Returns the new booking id on success, or `null` with [state.failure]
  /// populated. Never sends money, prices or totals to the server.
  Future<String?> submit() async {
    final current = state;
    if (_disposed || current.submitting) return null;
    if (!validate()) return null;
    final form = state;
    state = form.copyWith(submitting: true, clearFailure: true);
    try {
      final id =
          await ref.read(customerBookingRepositoryProvider).createBooking(
                CreateBookingInput(
                  addressLine: form.address.trim(),
                  area: form.area!,
                  city: 'Islamabad',
                  pickupDate: form.date!,
                  slot: form.slot!,
                  notes: form.notes.trim().isEmpty ? null : form.notes.trim(),
                  items: List.unmodifiable(form.items),
                ),
              );
      if (ref.exists(pickupsControllerProvider)) {
        ref.invalidate(pickupsControllerProvider);
      }
      if (ref.exists(homeBookingsProvider)) {
        ref.invalidate(homeBookingsProvider);
      }
      return id;
    } on AppFailure catch (failure) {
      if (failure.code == 'AUTH_REQUIRED') {
        _safeSet(
          state.copyWith(
            submitting: false,
            failure: const AppFailure(
              code: 'AUTH_REQUIRED',
              message: 'Your session expired. Sign in again.',
              isRetryable: false,
            ),
          ),
        );
        try {
          await ref.read(authControllerProvider.notifier).signOut();
        } catch (_) {
          // The router redirects once the session is cleared.
        }
      } else {
        _safeSet(
          state.copyWith(
            submitting: false,
            failure: failure.code == 'PRICE_MISSING'
                ? AppFailure(
                    code: failure.code,
                    message:
                        'One or more materials have no current rate. Refresh rates and try again.',
                    isRetryable: failure.isRetryable,
                  )
                : failure,
          ),
        );
      }
      return null;
    } catch (_) {
      _safeSet(
        state.copyWith(
          submitting: false,
          failure: const AppFailure(
            code: 'UNKNOWN',
            message: 'Something went wrong. Please retry.',
            isRetryable: true,
          ),
        ),
      );
      return null;
    }
  }

  void _safeSet(RequestFormState next) {
    if (_disposed) return;
    state = next;
  }
}
