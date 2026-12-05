import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/inputs/create_booking_input.dart';
import '../../domain/models/booking.dart';
import '../../domain/models/receipt.dart';
import '../../domain/repositories/customer_booking_repository.dart';
import 'error_mapper.dart';
import 'supabase_mappers.dart';

class SupabaseCustomerBookingRepository implements CustomerBookingRepository {
  SupabaseCustomerBookingRepository(this._client);
  final SupabaseClient _client;
  static const _select =
      '*, booking_items(*, material:materials(name)), collector:profiles!bookings_collector_id_fkey(full_name,phone), customer:profiles!bookings_customer_id_fkey(full_name,phone)';
  @override
  Future<String> createBooking(CreateBookingInput input) async {
    try {
      return (await _client.rpc('create_booking', params: {
        'p_address_line': input.addressLine,
        'p_area': input.area,
        'p_city': input.city,
        'p_pickup_date': DateFormat('yyyy-MM-dd').format(input.pickupDate),
        'p_slot': input.slot,
        'p_notes': input.notes,
        'p_items': input.items.map((e) => e.toMap()).toList()
      })) as String;
    } catch (e) {
      throw mapError(e);
    }
  }

  @override
  Future<Booking> fetchBooking(String id) async {
    try {
      return Booking.fromMap(asMap(await _client
          .from('bookings')
          .select(_select)
          .eq('id', id)
          .single()));
    } catch (e) {
      throw mapError(e);
    }
  }

  @override
  Future<List<Booking>> fetchMyBookings() async {
    try {
      return asMaps(await _client
              .from('bookings')
              .select(_select)
              .order('created_at', ascending: false))
          .map(Booking.fromMap)
          .toList();
    } catch (e) {
      throw mapError(e);
    }
  }

  @override
  Stream<Booking> watchBooking(String id) => _client
      .from('bookings')
      .stream(primaryKey: ['id'])
      .eq('id', id)
      .asyncMap((_) => fetchBooking(id));
  @override
  Future<void> cancelBooking(String id) async {
    try {
      await _client.rpc('cancel_booking', params: {'p_booking_id': id});
    } catch (e) {
      throw mapError(e);
    }
  }

  @override
  Future<void> confirmBooking(String id) async {
    try {
      await _client.rpc('confirm_booking', params: {'p_booking_id': id});
    } catch (e) {
      throw mapError(e);
    }
  }

  @override
  Future<Receipt> fetchReceipt(String id) async {
    try {
      return Receipt.fromMap(asMap(await _client
          .from('transactions')
          .select()
          .eq('booking_id', id)
          .single()));
    } catch (e) {
      throw mapError(e);
    }
  }
}
