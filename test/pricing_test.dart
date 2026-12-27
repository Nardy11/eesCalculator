import 'package:ees_calculator/Back%20End/Models/products.dart';
import 'package:ees_calculator/Back%20End/Models/user.dart';
import 'package:ees_calculator/Back%20End/Services/number_parser.dart';
import 'package:ees_calculator/Back%20End/Services/pricing.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('weight', () {
    double weigh(CableMetal metal) =>
        conductorWeight(metal: metal, metres: 100, ends: 30, diameter: .25);

    test('copper keeps the result of the old formula', () {
      // Old formula with 1 typed for 100 m.
      expect(weigh(CableMetal.copper), closeTo(1 * 30 * .7 * .25 * .25, 1e-9));
    });

    test('both factors match the physical density', () {
      for (final metal in CableMetal.values) {
        // cm³ of 100 m of 1 mm wire, times density, in kg.
        const volume = 3.14159265 / 4 * .01 * 10000;
        expect(
            metal.weightFactor, closeTo(volume * metal.density / 1000, .005));
      }
    });
  });

  test('coil cost adds up', () {
    final cost = CoilCost.calculate(
      metal: CableMetal.aluminium,
      metres: 500,
      ends: 10,
      diameter: 2.5,
      plasticWeight: 40,
      twistingCostPerKg: 18,
      metalPrice: 142,
      plasticPrice: 62,
    );
    expect(cost.metalWeight, closeTo(66.25, 1e-9));
    expect(cost.metalCost, closeTo(9407.5, 1e-6));
    expect(cost.plasticCost, 2480);
    expect(cost.manufacturingCost, closeTo(1192.5, 1e-6));
    expect(cost.coilPrice, closeTo(13080, 1e-6));
    expect(cost.coilPriceWithVat, closeTo(14911.2, 1e-6));
  });

  group('order', () {
    const prices = MaterialPrices(copper: 485.5, aluminium: 142, plastic: 62);
    const lines = [
      OrderLine(
          code: 'A',
          description: '',
          quantity: 250,
          copperWeight: .612,
          aluminiumWeight: 0,
          plasticWeight: .18),
      OrderLine(
          code: 'B',
          description: '',
          quantity: 3,
          copperWeight: 0,
          aluminiumWeight: .405,
          plasticWeight: .22),
    ];

    test('totals equal the sum of the lines', () {
      final totals = OrderTotals.of(lines, prices);
      expect(totals.cost,
          closeTo(lines.fold(0.0, (s, l) => s + l.cost(prices)), 1e-6));
      expect(totals.copperWeight, closeTo(153, 1e-9));
    });

    test('margin is added and unit price times quantity matches the line', () {
      final line = lines.first;
      expect(line.unitPrice(prices, 0), 308.29);
      expect(line.unitPrice(prices, 12), 345.28);
      expect(line.linePrice(prices, 12), 86320);
    });
  });

  group('Products.fromMap', () {
    test('old documents hold hundreds of metres and may use whole numbers', () {
      final p = Products.fromMap({
        'code': 'X',
        'numberOfMeters': 1,
        'numberOfEnds': 30.0,
        'plasticCost': 5,
        'coilPrice': 100,
        'materialType': 'الومنيوم',
      }, 'X');
      expect(p.numberOfMeters, 100);
      expect(p.numberOfEnds, 30);
      expect(p.plasticCost, 5.0);
      expect(p.metal, CableMetal.aluminium);
    });

    test('new documents keep real metres through a save and load', () {
      final old = Products.fromMap({'numberOfMeters': 2.5}, 'X');
      expect(old.numberOfMeters, 250);
      expect(Products.fromMap(old.toMap(), 'X').numberOfMeters, 250);
    });

    test('missing material means copper', () {
      expect(Products.fromMap({}, 'X').metal, CableMetal.copper);
      expect(CableMetal.fromStored('aluminum'), CableMetal.aluminium);
    });
  });

  test('a user without a name is greeted by their email', () {
    expect(User.fromMap({'email': 'sara@x.com'}, '1').name, 'sara');
  });

  test('numbers in Western and Arabic digits', () {
    expect(parseNumber('12.5'), 12.5);
    expect(parseNumber('١٢٫٥'), 12.5);
    expect(parseNumber('۱۲'), 12);
    expect(parseNumber('0,45'), .45);
    expect(parseNumber('1,250'), 1250);
    expect(parseNumber('١٬٢٥٠٫٥'), 1250.5);
    for (final bad in ['', 'abc', '1.2.3', '-5', '1e5', '.', '1,2,3']) {
      expect(parseNumber(bad), isNull, reason: bad);
    }
    expect(parseWholeNumber('3.0'), 3);
    expect(parseWholeNumber('3.5'), isNull);
    expect(formatNumber(1234567.891), '1,234,567.89');
    expect(formatCompact(100), '100');
    expect(formatCompact(1.5), '1.5');
  });
}
