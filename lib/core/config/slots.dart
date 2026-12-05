class PickupSlot {
  const PickupSlot(this.wire, this.label);
  final String wire;
  final String label;
}

abstract final class Slots {
  static const all = [
    PickupSlot('morning', 'Morning · 9 am – 12 pm'),
    PickupSlot('afternoon', 'Afternoon · 12 pm – 3 pm'),
    PickupSlot('evening', 'Evening · 3 pm – 6 pm')
  ];
}
