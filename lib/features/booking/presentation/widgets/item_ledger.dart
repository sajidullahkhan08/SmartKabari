import 'package:flutter/material.dart';

import '../../../../core/formatting/weight.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../domain/models/booking_item.dart';

class ItemLedger extends StatelessWidget {
  const ItemLedger({super.key, required this.items});
  final List<BookingItem> items;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          for (var index = 0; index < items.length; index++) ...[
            _ItemRow(item: items[index]),
            if (index < items.length - 1) const PerforatedDivider(),
          ],
        ],
      );
}

class _ItemRow extends StatelessWidget {
  const _ItemRow({required this.item});
  final BookingItem item;

  @override
  Widget build(BuildContext context) {
    final actual = item.actualGrams;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  item.materialName,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              PriceTag(pricePerKgPaisa: item.pricePerKgPaisa),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Wrap(
                  spacing: 12,
                  runSpacing: 4,
                  children: [
                    Text(
                        'Estimated ${Weight.formatGrams(item.estimatedGrams)}'),
                    if (actual != null)
                      Text('Actual ${Weight.formatGrams(actual)}'),
                  ],
                ),
              ),
              if (item.lineTotalPaisa != null) ...[
                const SizedBox(width: 8),
                MoneyText(
                  paisa: item.lineTotalPaisa!,
                  style: MoneyStyle.mono,
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
