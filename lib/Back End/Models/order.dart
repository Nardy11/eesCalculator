import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;
import 'package:ees_calculator/Back%20End/Services/pricing.dart';

/// A customer order stored in the Firestore `Orders` collection, with the
/// material prices it was costed at.
class Order {
  const Order({
    required this.id,
    required this.customerName,
    required this.createdAt,
    required this.createdBy,
    required this.prices,
    required this.lines,
  });

  final String id;
  final String customerName;
  final DateTime createdAt;
  final String createdBy;
  final MaterialPrices prices;
  final List<OrderLine> lines;

  double get cost => OrderTotals.of(lines, prices).cost;

  /// Printed on the order's reports.
  String get reference => orderReference(createdAt);

  Map<String, dynamic> toMap() => {
        'customerName': customerName,
        'createdAt': Timestamp.fromDate(createdAt),
        'createdBy': createdBy,
        'copperPrice': prices.copper,
        'aluminiumPrice': prices.aluminium,
        'plasticPrice': prices.plastic,
        // A snapshot for people reading the database. The app recalculates it.
        'cost': cost,
        'lines': [
          for (final line in lines)
            {
              'code': line.code,
              'description': line.description,
              'quantity': line.quantity,
              'copperWeight': line.copperWeight,
              'aluminiumWeight': line.aluminiumWeight,
              'plasticWeight': line.plasticWeight,
              'manufacturingCost': line.manufacturingCost,
            },
        ],
      };

  factory Order.fromMap(Map<String, dynamic> data, String id) {
    double number(Object? value) => value is num ? value.toDouble() : 0;
    String text(Object? value) => value?.toString() ?? '';
    final created = data['createdAt'];
    return Order(
      id: id,
      customerName: text(data['customerName']),
      createdAt: created is Timestamp ? created.toDate() : DateTime(2000),
      createdBy: text(data['createdBy']),
      prices: MaterialPrices(
        copper: number(data['copperPrice']),
        aluminium: number(data['aluminiumPrice']),
        plastic: number(data['plasticPrice']),
      ),
      lines: [
        for (final line in data['lines'] as List? ?? const [])
          if (line is Map)
            OrderLine(
              code: text(line['code']),
              description: text(line['description']),
              quantity: number(line['quantity']),
              copperWeight: number(line['copperWeight']),
              aluminiumWeight: number(line['aluminiumWeight']),
              plasticWeight: number(line['plasticWeight']),
              manufacturingCost: number(line['manufacturingCost']),
            ),
      ],
    );
  }
}

/// EES-20261227-140509
String orderReference(DateTime d) {
  String two(int n) => n.toString().padLeft(2, '0');
  return 'EES-${d.year}${two(d.month)}${two(d.day)}-'
      '${two(d.hour)}${two(d.minute)}${two(d.second)}';
}
