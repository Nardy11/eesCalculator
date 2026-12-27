import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;
import 'package:ees_calculator/Back%20End/Controllers/order_controller.dart';
import 'package:ees_calculator/Back%20End/Controllers/product_controller.dart';
import 'package:ees_calculator/Back%20End/Controllers/user_controller.dart';
import 'package:ees_calculator/Back%20End/Models/order.dart';
import 'package:ees_calculator/Back%20End/Models/products.dart';
import 'package:ees_calculator/Back%20End/Models/user.dart';
import 'package:ees_calculator/Back%20End/Reports/report_data.dart';
import 'package:ees_calculator/Back%20End/Reports/report_saver.dart';

/// Signs in with the password "secret".
class FakeAuth implements AuthService {
  FakeAuth({this.current, this.delay = Duration.zero});
  User? current;
  final Duration delay;
  SignInProblem? problem;

  static const user =
      User(id: '1', name: 'أحمد', email: 'ahmed@example.com', role: 'admin');

  @override
  Future<User> signIn(String email, String password) async {
    await Future<void>.delayed(delay);
    if (problem != null) throw SignInException(problem!);
    if (password != 'secret') {
      throw const SignInException(SignInProblem.wrongDetails);
    }
    return current = user;
  }

  @override
  Future<User?> restoreSession() async => current;

  @override
  Future<void> signOut() async => current = null;
}

/// Keeps products in memory, stored as Firestore would store them.
class FakeProducts implements ProductService {
  FakeProducts(List<Map<String, dynamic>> documents,
      {this.delay = Duration.zero}) {
    for (final d in documents) {
      this.documents[d['code'] as String] = d;
    }
  }

  final documents = <String, Map<String, dynamic>>{};
  final Duration delay;
  bool failing = false;

  Future<void> _wait() async {
    await Future<void>.delayed(delay);
    if (failing) throw Exception('offline');
  }

  @override
  Future<List<Products>> getAllProducts() async {
    await _wait();
    return [
      for (final e in documents.entries) Products.fromMap(e.value, e.key),
    ];
  }

  @override
  Future<Products?> getProductById(String productId) async {
    await _wait();
    final data = documents[productId];
    return data == null ? null : Products.fromMap(data, productId);
  }

  @override
  Future<void> saveProduct(Products product) async {
    await _wait();
    documents[product.id] = product.toMap();
  }
}

/// Keeps orders in memory, stored as Firestore would store them.
class FakeOrders implements OrderService {
  FakeOrders(Map<String, Map<String, dynamic>> documents,
      {this.delay = Duration.zero})
      : documents = {...documents};

  final Map<String, Map<String, dynamic>> documents;
  final Duration delay;
  Object? problem;
  int _next = 0;

  Future<void> _wait() async {
    await Future<void>.delayed(delay);
    if (problem != null) throw problem!;
  }

  @override
  String newId() => 'new-${_next++}';

  @override
  Future<List<Order>> getOrders() async {
    await _wait();
    return [
      for (final e in documents.entries) Order.fromMap(e.value, e.key),
    ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<void> saveOrder(Order order) async {
    await _wait();
    documents[order.id] = order.toMap();
  }
}

/// Records reports instead of saving files.
class FakeReports extends ReportSaver {
  FakeReports();
  final saved = <(ReportData, ReportFormat)>[];

  @override
  Future<void> save(ReportData data, ReportFormat format) async =>
      saved.add((data, format));
}

/// Saved by the old version: no `metersUnit`, 1 = 100 m, whole numbers as int.
final sampleDocuments = <Map<String, dynamic>>[
  for (final (code, text, diameter, ends, metres, plastic, metal) in [
    ('101', 'سلك نحاس معزول PVC مقاس 1.5 مم² أحمر', .25, 30, 1, .9, 'النحاس'),
    ('102', 'سلك نحاس معزول PVC مقاس 2.5 مم² أزرق', .25, 50, 1, 1.2, 'النحاس'),
    ('103', 'سلك نحاس معزول PVC مقاس 4 مم²', .30, 56, 1, 1.6, 'النحاس'),
    ('110', 'كابل نحاس مرن 3 × 2.5 مم² بغلاف أسود', .25, 150, 1, 6, 'النحاس'),
    ('112', 'كابل نحاس 4 × 16 مم² ضغط منخفض', 1.7, 28, 5, 95, 'النحاس'),
    ('201', 'كابل ألومنيوم XLPE مقاس 50 مم²', 2.5, 10, 5, 40, 'الومنيوم'),
    ('202', 'كابل ألومنيوم هوائي 3 × 35 مم²', 2.4, 24, 10, 120, 'الومنيوم'),
  ])
    {
      'code': code,
      'productDescription': text,
      'wireDiameter': diameter,
      'numberOfEnds': ends,
      'numberOfMeters': metres,
      'plasticWeight': plastic,
      'coilWeight': 3,
      'twistingCostPerKg': 18,
      'materialType': metal,
    },
];

/// Item 101 is in all three orders, 110 in two, 201 and X9 in one each.
final sampleOrders = <String, Map<String, dynamic>>{
  for (final (id, customer, day, copperPrice, lines) in [
    (
      'o1',
      'شركة النور للمقاولات',
      3,
      470,
      [('101', 100, 1.3125), ('110', 20, 6.5625)]
    ),
    (
      'o2',
      'مؤسسة الفجر للكهرباء',
      12,
      480,
      [('101', 250, 1.3125), ('201', 8, 0)]
    ),
    (
      'o3',
      'مصنع الأمل',
      21,
      485.5,
      [('101', 60, 1.4), ('110', 20, 6.5625), ('X9', 15, 2)]
    ),
  ])
    id: {
      'customerName': customer,
      'createdAt': Timestamp.fromDate(DateTime(2026, 12, day, 10, 30)),
      'createdBy': 'أحمد',
      'copperPrice': copperPrice,
      'aluminiumPrice': 142,
      'plasticPrice': 62,
      'lines': [
        for (final (code, quantity, copper) in lines)
          {
            'code': code,
            'description': sampleDocuments.firstWhere((d) => d['code'] == code,
                orElse: () => {
                      'productDescription': 'كابل خاص 2 × 10 مم²'
                    })['productDescription'],
            'quantity': quantity,
            'copperWeight': copper,
            'aluminiumWeight': copper == 0 ? 66.25 : 0,
            'plasticWeight': .9,
            'manufacturingCost': 23.625,
          },
      ],
    },
};
