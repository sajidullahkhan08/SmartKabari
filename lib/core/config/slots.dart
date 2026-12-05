class Slot {
  const Slot(this.wire, this.label);
  final String wire;
  final String label;
}

abstract final class Slots {
  static const all = [
    Slot('morning', 'Morning · 9 am – 12 pm'),
    Slot('afternoon', 'Afternoon · 12 pm – 3 pm'),
    Slot('evening', 'Evening · 3 pm – 6 pm')
  ];
}
