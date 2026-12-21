import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/models/booking.dart';
import '../../domain/models/collector_earnings.dart';
import '../../domain/models/open_job.dart';
import '../../domain/repositories/collector_repository.dart';
import 'error_mapper.dart';
import 'supabase_mappers.dart';

class SupabaseCollectorRepository implements CollectorRepository {
  SupabaseCollectorRepository(this._client);
  final SupabaseClient _client;
  static const _select =
      '*, booking_items(*, material:materials(name,category)), '
      'customer:profiles!bookings_customer_id_fkey(full_name,phone), '
      'collector:profiles!bookings_collector_id_fkey(full_name,phone)';
  @override
  Future<void> acceptBooking(String id) => _rpc('accept_booking', id);
  @override
  Future<void> startBooking(String id) => _rpc('start_booking', id);
  Future<void> _rpc(String name, String id) async {
    try {
      await _client.rpc(name, params: {'p_booking_id': id});
    } catch (e) {
      throw mapError(e);
    }
  }

  @override
  Future<List<OpenJob>> fetchOpenJobs() async {
    try {
      return asMaps(await _client.rpc('list_open_jobs'))
          .map(OpenJob.fromMap)
          .toList();
    } catch (e) {
      throw mapError(e);
    }
  }

  @override
  Future<OpenJob?> fetchOpenJob(String id) async {
    try {
      final v = await _client.rpc('get_open_job', params: {'p_booking_id': id});
      return v == null ? null : OpenJob.fromMap(asMap(v));
    } catch (e) {
      throw mapError(e);
    }
  }

  @override
  Future<List<Booking>> fetchMyCollectorJobs() async {
    try {
      return asMaps(await _client
              .from('bookings')
              .select(_select)
              .eq('collector_id', _client.auth.currentUser!.id)
              .order('created_at', ascending: false))
          .map(Booking.fromMap)
          .toList();
    } catch (e) {
      throw mapError(e);
    }
  }

  @override
  Future<int> submitWeights(String id, Map<String, int> grams) async {
    try {
      return (await _client.rpc('submit_weights', params: {
        'p_booking_id': id,
        'p_items': grams.entries
            .map((e) => {'material_id': e.key, 'grams': e.value})
            .toList()
      }) as num)
          .toInt();
    } catch (e) {
      throw mapError(e);
    }
  }

  @override
  Future<CollectorEarnings> fetchMyEarnings() async {
    try {
      final rows = asMaps(await _client
          .from('transactions')
          .select('amount_paisa,paid_at,booking_id,booking:bookings(slip_no)')
          .eq('collector_id', _client.auth.currentUser!.id)
          .order('paid_at', ascending: false));
      final entries = rows
          .map((r) => EarningsEntry(
              slipNo: ((r['booking'] as Map?)?['slip_no'] ?? '') as String,
              amountPaisa: (r['amount_paisa'] as num).toInt(),
              paidAt: DateTime.parse(r['paid_at'] as String),
              bookingId: r['booking_id'] as String?))
          .toList();
      return CollectorEarnings(
          totalPaisa: entries.fold(0, (v, e) => v + e.amountPaisa),
          entries: entries);
    } catch (e) {
      throw mapError(e);
    }
  }
}
