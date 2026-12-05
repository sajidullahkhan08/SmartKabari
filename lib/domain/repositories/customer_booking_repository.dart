import '../inputs/create_booking_input.dart';
import '../models/booking.dart';
import '../models/receipt.dart';

abstract interface class CustomerBookingRepository {
  Future<String> createBooking(CreateBookingInput input);
  Future<List<Booking>> fetchMyBookings();
  Future<Booking> fetchBooking(String bookingId);
  Stream<Booking> watchBooking(String bookingId);
  Future<void> cancelBooking(String bookingId);
  Future<void> confirmBooking(String bookingId);
  Future<Receipt> fetchReceipt(String bookingId);
}
