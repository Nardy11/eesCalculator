import 'package:ees_calculator/Back%20End/Services/pricing.dart';

/// A cable product stored in the Firestore `Products` collection.
///
/// The cost fields are a snapshot of the prices on the day the product was
/// saved. The price table always recalculates them from the current prices.
class Products {
  const Products({
    required this.id,
    required this.code,
    required this.productDescription,
    required this.wireDiameter,
    required this.numberOfEnds,
    required this.numberOfMeters,
    required this.twistingCostPerKg,
    required this.coilWeight,
    required this.plasticWeight,
    required this.plasticCost,
    required this.rawMaterialCost,
    required this.manufacturingCost,
    required this.coilPrice,
    required this.coilPriceInvoice,
    required this.materialType,
    required this.materialWeight,
    required this.materialCost,
  });

  final String id;
  final String code;
  final String productDescription;

  /// mm
  final double wireDiameter;
  final int numberOfEnds;

  /// Always real metres here, whatever unit the document was saved in.
  final double numberOfMeters;
  final double materialWeight;
  final double twistingCostPerKg;
  final double materialCost;
  final double coilWeight;
  final double plasticWeight;
  final double plasticCost;
  final double rawMaterialCost;
  final double manufacturingCost;
  final double coilPrice;
  final double coilPriceInvoice;

  /// Raw Firestore value; read it through [metal].
  final String materialType;

  CableMetal get metal => CableMetal.fromStored(materialType);

  /// Marks documents whose `numberOfMeters` is in real metres.
  static const String metresUnit = 'm';

  Map<String, dynamic> toMap() => {
        'id': id,
        'code': code,
        'productDescription': productDescription,
        'wireDiameter': wireDiameter,
        'numberOfEnds': numberOfEnds,
        'numberOfMeters': numberOfMeters,
        'metersUnit': metresUnit,
        'materialWeight': materialWeight,
        'twistingCostPerKg': twistingCostPerKg,
        'materialCost': materialCost,
        'coilWeight': coilWeight,
        'plasticWeight': plasticWeight,
        'plasticCost': plasticCost,
        'rawMaterialCost': rawMaterialCost,
        'manufacturingCost': manufacturingCost,
        'coilPrice': coilPrice,
        'coilPriceInvoice': coilPriceInvoice,
        'materialType': materialType,
      };

  factory Products.fromMap(Map<String, dynamic> data, String documentId) {
    // Documents saved before version 1.1 have no `metersUnit` and hold
    // hundreds of metres (1 = 100 m).
    final metres = _number(data['numberOfMeters']);
    final isMetres = data['metersUnit'] == metresUnit;
    return Products(
      id: documentId,
      code: _text(data['code']),
      productDescription: _text(data['productDescription']),
      wireDiameter: _number(data['wireDiameter']),
      numberOfEnds: _number(data['numberOfEnds']).round(),
      numberOfMeters: isMetres ? metres : metres * 100,
      twistingCostPerKg: _number(data['twistingCostPerKg']),
      coilWeight: _number(data['coilWeight']),
      plasticWeight: _number(data['plasticWeight']),
      plasticCost: _number(data['plasticCost']),
      rawMaterialCost: _number(data['rawMaterialCost']),
      manufacturingCost: _number(data['manufacturingCost']),
      coilPrice: _number(data['coilPrice']),
      coilPriceInvoice: _number(data['coilPriceInvoice']),
      materialType: _text(data['materialType']),
      materialWeight: _number(data['materialWeight']),
      materialCost: _number(data['materialCost']),
    );
  }

  /// Firestore returns whole numbers as int, and old rows may hold text.
  static double _number(Object? value) => switch (value) {
        num n => n.toDouble(),
        String s => double.tryParse(s) ?? 0,
        _ => 0,
      };

  static String _text(Object? value) => value?.toString() ?? '';
}
