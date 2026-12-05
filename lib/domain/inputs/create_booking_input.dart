import 'booking_item_input.dart';

class CreateBookingInput {
  const CreateBookingInput(
      {required this.addressLine,
      required this.area,
      required this.city,
      required this.pickupDate,
      required this.slot,
      required this.items,
      this.notes});
  final String addressLine, area, city, slot;
  final DateTime pickupDate;
  final String? notes;
  final List<BookingItemInput> items;
}
