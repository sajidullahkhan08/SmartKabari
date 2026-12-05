enum UserRole {
  customer,
  collector;

  static UserRole fromWire(String value) => switch (value) {
        'customer' => customer,
        'collector' => collector,
        _ => throw FormatException('Unknown user role: $value')
      };
}

enum AccountStatus {
  pending,
  active,
  suspended;

  static AccountStatus fromWire(String value) => switch (value) {
        'pending' => pending,
        'active' => active,
        'suspended' => suspended,
        _ => throw FormatException('Unknown account status: $value')
      };
}

enum BookingStatus {
  requested,
  accepted,
  inProgress,
  weighed,
  completed,
  cancelled;

  String get wire => switch (this) {
        requested => 'requested',
        accepted => 'accepted',
        inProgress => 'in_progress',
        weighed => 'weighed',
        completed => 'completed',
        cancelled => 'cancelled'
      };
  static BookingStatus fromWire(String value) =>
      BookingStatus.values.firstWhere((e) => e.wire == value,
          orElse: () =>
              throw FormatException('Unknown booking status: $value'));
  bool get isTerminal => this == completed || this == cancelled;
  String get label => switch (this) {
        requested => 'Looking for a kabariwala',
        accepted => 'Kabariwala assigned',
        inProgress => 'Trip started',
        weighed => 'Weights recorded',
        completed => 'Completed',
        cancelled => 'Cancelled'
      };
}
