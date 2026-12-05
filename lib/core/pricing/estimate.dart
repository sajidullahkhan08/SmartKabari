import '../../domain/inputs/booking_item_input.dart';

abstract final class Pricing {
  static int lineTotalPaisa(int grams, int pricePerKgPaisa) =>
      (grams * pricePerKgPaisa + 500) ~/ 1000;
  static int totalPaisa(
          Iterable<BookingItemInput> items, Map<String, int> prices) =>
      items.fold(
          0,
          (sum, item) =>
              sum + lineTotalPaisa(item.grams, prices[item.materialId] ?? 0));
}
