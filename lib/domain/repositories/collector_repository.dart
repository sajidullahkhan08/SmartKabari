import '../models/booking.dart';
import '../models/collector_earnings.dart';
import '../models/open_job.dart';

abstract interface class CollectorRepository {
  Future<List<OpenJob>> fetchOpenJobs();
  Future<OpenJob?> fetchOpenJob(String bookingId);
  Future<List<Booking>> fetchMyCollectorJobs();
  Future<void> acceptBooking(String bookingId);
  Future<void> startBooking(String bookingId);
  Future<int> submitWeights(
      String bookingId, Map<String, int> gramsByMaterialId);
  Future<CollectorEarnings> fetchMyEarnings();
}
