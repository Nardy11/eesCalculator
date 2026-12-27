import 'package:ees_calculator/config/app_settings.dart';
import 'package:ees_calculator/Back%20End/Models/products.dart';
import 'package:ees_calculator/Back%20End/Services/number_parser.dart';

/// Every formula in the app lives in this file.

/// VAT added to the "with invoice" price.
const double vatRate = 0.14;

/// Shown on screen for reference only; no total uses it.
const double plasticDensity = 1.20;

enum CableMetal {
  /// 8.96 g/cm³ x pi/4 = 0.70 kg per 100 m of 1 mm wire.
  copper(
    storedName: 'النحاس',
    weightFactor: 0.7,
    density: 8.96,
  ),

  /// 2.70 g/cm³ x pi/4 = 0.212 kg per 100 m of 1 mm wire.
  aluminium(
    storedName: 'الومنيوم',
    weightFactor: 0.212,
    density: 2.70,
  );

  const CableMetal({
    required this.storedName,
    required this.weightFactor,
    required this.density,
  });

  /// Value of `materialType` in Firestore. Existing documents use this
  /// spelling, so do not correct it.
  final String storedName;

  /// Name shown to people.
  String get label => switch (this) {
        copper => tr('النحاس', 'Copper'),
        aluminium => tr('الألومنيوم', 'Aluminium'),
      };

  /// kg per 100 m of a single 1 mm wire.
  final double weightFactor;

  /// g/cm³
  final double density;

  static CableMetal fromStored(String? value) {
    final text = (value ?? '').toLowerCase();
    if (text.contains('لوم') || text.contains('alum')) return aluminium;
    return copper;
  }
}

/// Conductor weight in kg. [metres] are real metres, [diameter] is in mm.
double conductorWeight({
  required CableMetal metal,
  required double metres,
  required int ends,
  required double diameter,
}) =>
    metres / 100 * ends * metal.weightFactor * diameter * diameter;

/// The full price breakdown of one coil.
class CoilCost {
  const CoilCost._({
    required this.metalWeight,
    required this.metalCost,
    required this.plasticCost,
    required this.manufacturingCost,
  });

  factory CoilCost.calculate({
    required CableMetal metal,
    required double metres,
    required int ends,
    required double diameter,
    required double plasticWeight,
    required double twistingCostPerKg,
    required double metalPrice,
    required double plasticPrice,
  }) {
    final weight = conductorWeight(
        metal: metal, metres: metres, ends: ends, diameter: diameter);
    return CoilCost._(
      metalWeight: weight,
      metalCost: weight * metalPrice,
      plasticCost: plasticWeight * plasticPrice,
      manufacturingCost: weight * twistingCostPerKg,
    );
  }

  /// Prices [product] as if it were made of [metal].
  factory CoilCost.ofProduct(
    Products product, {
    required CableMetal metal,
    required double metalPrice,
    required double plasticPrice,
  }) =>
      CoilCost.calculate(
        metal: metal,
        metres: product.numberOfMeters,
        ends: product.numberOfEnds,
        diameter: product.wireDiameter,
        plasticWeight: product.plasticWeight,
        twistingCostPerKg: product.twistingCostPerKg,
        metalPrice: metalPrice,
        plasticPrice: plasticPrice,
      );

  final double metalWeight;
  final double metalCost;
  final double plasticCost;
  final double manufacturingCost;

  double get rawMaterialCost => metalCost + plasticCost;
  double get coilPrice => rawMaterialCost + manufacturingCost;
  double get coilPriceWithVat => coilPrice * (1 + vatRate);
}

/// Prices per kg used for a customer order.
class MaterialPrices {
  const MaterialPrices({
    required this.copper,
    required this.aluminium,
    required this.plastic,
  });

  final double copper;
  final double aluminium;
  final double plastic;
}

/// One line of a customer order. Weights are kg per unit, and
/// [manufacturingCost] is EGP per unit.
class OrderLine {
  const OrderLine({
    required this.code,
    required this.description,
    required this.quantity,
    required this.copperWeight,
    required this.aluminiumWeight,
    required this.plasticWeight,
    this.manufacturingCost = 0,
  });

  final String code;
  final String description;
  final double quantity;
  final double copperWeight;
  final double aluminiumWeight;
  final double plasticWeight;
  final double manufacturingCost;

  OrderLine withQuantity(double quantity) => OrderLine(
        code: code,
        description: description,
        quantity: quantity,
        copperWeight: copperWeight,
        aluminiumWeight: aluminiumWeight,
        plasticWeight: plasticWeight,
        manufacturingCost: manufacturingCost,
      );

  double get totalCopperWeight => copperWeight * quantity;
  double get totalAluminiumWeight => aluminiumWeight * quantity;
  double get totalPlasticWeight => plasticWeight * quantity;
  double get totalManufacturingCost => manufacturingCost * quantity;

  double copperCost(MaterialPrices p) => totalCopperWeight * p.copper;
  double aluminiumCost(MaterialPrices p) => totalAluminiumWeight * p.aluminium;
  double plasticCost(MaterialPrices p) => totalPlasticWeight * p.plastic;
  double cost(MaterialPrices p) =>
      copperCost(p) +
      aluminiumCost(p) +
      plasticCost(p) +
      totalManufacturingCost;

  /// Selling price of one unit, rounded so that the printed unit price times
  /// the quantity gives the printed line total.
  double unitPrice(MaterialPrices p, double marginPercent) => quantity == 0
      ? 0
      : roundMoney(cost(p) / quantity * (1 + marginPercent / 100));

  double linePrice(MaterialPrices p, double marginPercent) =>
      roundMoney(unitPrice(p, marginPercent) * quantity);
}

class OrderTotals {
  factory OrderTotals.of(Iterable<OrderLine> lines, MaterialPrices prices) {
    var copperWeight = 0.0, aluminiumWeight = 0.0, plasticWeight = 0.0;
    var manufacturing = 0.0;
    for (final line in lines) {
      copperWeight += line.totalCopperWeight;
      aluminiumWeight += line.totalAluminiumWeight;
      plasticWeight += line.totalPlasticWeight;
      manufacturing += line.totalManufacturingCost;
    }
    return OrderTotals._(
      copperWeight: copperWeight,
      aluminiumWeight: aluminiumWeight,
      plasticWeight: plasticWeight,
      copperCost: copperWeight * prices.copper,
      aluminiumCost: aluminiumWeight * prices.aluminium,
      plasticCost: plasticWeight * prices.plastic,
      manufacturingCost: manufacturing,
    );
  }

  const OrderTotals._({
    required this.copperWeight,
    required this.aluminiumWeight,
    required this.plasticWeight,
    required this.copperCost,
    required this.aluminiumCost,
    required this.plasticCost,
    required this.manufacturingCost,
  });

  final double copperWeight;
  final double aluminiumWeight;
  final double plasticWeight;
  final double copperCost;
  final double aluminiumCost;
  final double plasticCost;
  final double manufacturingCost;

  double get cost =>
      copperCost + aluminiumCost + plasticCost + manufacturingCost;
}
