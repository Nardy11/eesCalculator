import 'package:ees_calculator/Back%20End/Models/order.dart';
import 'package:ees_calculator/Back%20End/Models/products.dart';
import 'package:ees_calculator/Back%20End/Services/pricing.dart';

/// A line suggested for a new order.
class TemplateLine {
  const TemplateLine(this.line, {this.pastQuantities = const []});

  /// The quantity is 0 when the person has to choose it.
  final OrderLine line;

  /// What earlier orders used, when they do not settle the quantity.
  final List<double> pastQuantities;
}

/// Two lines are the same product when their codes match. Lines without a code
/// are compared by description.
String productKey(OrderLine line) {
  final code = line.code.trim().toLowerCase();
  if (code.isNotEmpty) return 'code:$code';
  return 'text:${line.description.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ')}';
}

/// Builds the lines of a new order from old ones.
///
/// One order is copied as it is. From several, each product is taken once:
/// - in a single order only: with its quantity
/// - more than once: without a quantity, so that the person decides
///
/// The newest order wins when the weights of a product differ.
List<TemplateLine> linesFromOrders(List<Order> orders) {
  if (orders.isEmpty) return const [];
  if (orders.length == 1) {
    return [for (final line in orders.single.lines) TemplateLine(line)];
  }
  final newestFirst = [...orders]
    ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  final found = <String, List<OrderLine>>{};
  for (final order in newestFirst) {
    for (final line in order.lines) {
      (found[productKey(line)] ??= []).add(line);
    }
  }
  return [
    for (final same in found.values)
      same.length == 1
          ? TemplateLine(same.single)
          : TemplateLine(
              same.first.withQuantity(0),
              pastQuantities: [for (final line in same) line.quantity],
            ),
  ];
}

/// One unit of the order line is one coil of the product, so its cost matches
/// the coil price in the price table.
OrderLine lineFromProduct(Products product) {
  final weight = conductorWeight(
    metal: product.metal,
    metres: product.numberOfMeters,
    ends: product.numberOfEnds,
    diameter: product.wireDiameter,
  );
  final copper = product.metal == CableMetal.copper;
  return OrderLine(
    code: product.code,
    description: product.productDescription,
    quantity: 0,
    copperWeight: copper ? weight : 0,
    aluminiumWeight: copper ? 0 : weight,
    plasticWeight: product.plasticWeight,
    manufacturingCost: weight * product.twistingCostPerKg,
  );
}
