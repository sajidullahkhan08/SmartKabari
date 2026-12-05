import '../enums.dart';
import 'booking_item.dart';

class Booking {
  const Booking(
      {required this.id,
      required this.slipNo,
      required this.status,
      required this.addressLine,
      required this.area,
      required this.city,
      required this.pickupDate,
      required this.slot,
      required this.estimatedTotalPaisa,
      required this.items,
      this.finalTotalPaisa,
      this.collectorName,
      this.collectorPhone,
      this.customerName,
      this.customerPhone});
  final String id, slipNo, addressLine, area, city, slot;
  final BookingStatus status;
  final DateTime pickupDate;
  final int estimatedTotalPaisa;
  final int? finalTotalPaisa;
  final List<BookingItem> items;
  final String? collectorName, collectorPhone, customerName, customerPhone;
  bool get isActive => !status.isTerminal;
  bool get isTerminal => status.isTerminal;
  bool get canCancel =>
      status == BookingStatus.requested || status == BookingStatus.accepted;
  bool get canConfirm => status == BookingStatus.weighed;
  String? get firstNameOfCollector =>
      collectorName?.trim().split(RegExp(r'\s+')).first;
  factory Booking.fromMap(Map<String, dynamic> m) {
    final c = m['collector'] as Map<String, dynamic>?;
    final u = m['customer'] as Map<String, dynamic>?;
    return Booking(
        id: m['id'] as String,
        slipNo: m['slip_no'] as String,
        status: BookingStatus.fromWire(m['status'] as String),
        addressLine: m['address_line'] as String,
        area: m['area'] as String,
        city: m['city'] as String,
        pickupDate: DateTime.parse(m['pickup_date'] as String),
        slot: m['slot'] as String,
        estimatedTotalPaisa: (m['estimated_total_paisa'] as num).toInt(),
        finalTotalPaisa: (m['final_total_paisa'] as num?)?.toInt(),
        items: ((m['booking_items'] as List? ?? const [])
                .cast<Map<String, dynamic>>())
            .map(BookingItem.fromMap)
            .toList(),
        collectorName: c?['full_name'] as String?,
        collectorPhone: c?['phone'] as String?,
        customerName: u?['full_name'] as String?,
        customerPhone: u?['phone'] as String?);
  }
}
