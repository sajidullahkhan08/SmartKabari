import '../../domain/enums.dart';

/// Short "what happens next" copy for each booking status, shared by the
/// customer and collector screens.
String customerNextStep(BookingStatus status) => switch (status) {
      BookingStatus.requested =>
        'Waiting for a kabariwala to accept. We will notify you.',
      BookingStatus.accepted =>
        'A kabariwala is assigned. Keep your scrap ready for the pickup window.',
      BookingStatus.inProgress =>
        'Your kabariwala has started the trip and will weigh each material.',
      BookingStatus.weighed =>
        'Weights are recorded. Review the final total and confirm the cash payment.',
      BookingStatus.completed =>
        'Pickup complete. Your receipt is saved in Pickups.',
      BookingStatus.cancelled => 'This pickup was cancelled.',
    };

String collectorNextStep(BookingStatus status) => switch (status) {
      BookingStatus.requested =>
        'Accept this pickup to see the address and contact.',
      BookingStatus.accepted =>
        'Contact the customer if needed, then start the trip when you arrive.',
      BookingStatus.inProgress =>
        'Record the actual weight of every material, then submit.',
      BookingStatus.weighed =>
        'Waiting for the customer to confirm the cash payment.',
      BookingStatus.completed => 'Payment recorded. This pickup is complete.',
      BookingStatus.cancelled => 'The customer cancelled this pickup.',
    };

String bookingStatusLabel(BookingStatus status) => status.label;
