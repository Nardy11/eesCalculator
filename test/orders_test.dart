import 'package:ees_calculator/Back%20End/Models/order.dart';
import 'package:ees_calculator/Back%20End/Models/products.dart';
import 'package:ees_calculator/Back%20End/Services/order_templates.dart';
import 'package:ees_calculator/Back%20End/Services/pricing.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fakes.dart';

Order _sample(String id) => Order.fromMap(sampleOrders[id]!, id);

void main() {
  group('lines from old orders', () {
    test('one order is copied as it is', () {
      final lines = linesFromOrders([_sample('o1')]);
      expect([for (final l in lines) (l.line.code, l.line.quantity)],
          [('101', 100), ('110', 20)]);
    });

    test('several orders give each product once', () {
      final lines =
          linesFromOrders([_sample('o1'), _sample('o2'), _sample('o3')]);
      final byCode = {for (final l in lines) l.line.code: l};
      expect(lines, hasLength(4));

      // In one order only: the quantity is kept.
      expect(byCode['201']!.line.quantity, 8);
      expect(byCode['X9']!.line.quantity, 15);

      // In more than one: the person decides, even when they all agree.
      expect(byCode['101']!.line.quantity, 0);
      expect(byCode['101']!.pastQuantities, [60, 250, 100]);
      expect(byCode['110']!.line.quantity, 0);
      expect(byCode['110']!.pastQuantities, [20, 20]);

      // The newest order has the weight 1.4.
      expect(byCode['101']!.line.copperWeight, 1.4);
    });

    test('products without a code are matched by description', () {
      OrderLine line(String code, String text) => OrderLine(
          code: code,
          description: text,
          quantity: 1,
          copperWeight: 1,
          aluminiumWeight: 0,
          plasticWeight: 0);
      expect(
          productKey(line('', ' Cable  A ')), productKey(line('', 'cable a')));
      expect(productKey(line('a1', 'x')), productKey(line('A1 ', 'y')));
      expect(productKey(line('a', 'x')), isNot(productKey(line('', 'a'))));
    });

    test('no orders give no lines', () => expect(linesFromOrders([]), isEmpty));
  });

  test('a saved product costs the same in an order as in the price table', () {
    const prices = MaterialPrices(copper: 485.5, aluminium: 142, plastic: 62);
    for (final data in sampleDocuments) {
      final product = Products.fromMap(data, data['code'] as String);
      final coil = CoilCost.ofProduct(product,
          metal: product.metal,
          metalPrice: product.metal == CableMetal.copper ? 485.5 : 142,
          plasticPrice: 62);
      final line = lineFromProduct(product).withQuantity(3);
      expect(line.cost(prices), closeTo(coil.coilPrice * 3, 1e-6));
      expect(OrderTotals.of([line], prices).cost,
          closeTo(coil.coilPrice * 3, 1e-6));
    }
  });

  test('an order survives saving and loading', () {
    final order = _sample('o3');
    final copy = Order.fromMap(order.toMap(), 'o3');
    expect(copy.toMap(), order.toMap());
    expect(copy.reference, 'EES-20261221-103000');
    expect(copy.lines.first.manufacturingCost, 23.625);
  });

  test('damaged documents do not stop the list from loading', () {
    final order = Order.fromMap({
      'lines': [null, 'x', {}]
    }, 'bad');
    expect(order.lines, hasLength(1));
    expect(order.customerName, '');
  });
}
