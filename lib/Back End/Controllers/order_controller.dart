import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import 'package:ees_calculator/Back%20End/Models/order.dart';

/// Reads and writes the `Orders` collection. Errors are passed on so that each
/// page can offer a retry.
class OrderService {
  static const String collectionName = 'Orders';

  /// The newest orders. Older ones stay in the database.
  static const int limit = 500;

  // Looked up on use, because Firebase starts after the app does.
  CollectionReference<Map<String, dynamic>> get _orders =>
      FirebaseFirestore.instance.collection(collectionName);

  /// An ID for an order that has not been saved yet.
  String newId() => _orders.doc().id;

  /// Newest first.
  Future<List<Order>> getOrders() async {
    final snapshot =
        await _orders.orderBy('createdAt', descending: true).limit(limit).get();
    return [for (final doc in snapshot.docs) Order.fromMap(doc.data(), doc.id)];
  }

  /// Creates the order, or replaces the one with the same ID.
  Future<void> saveOrder(Order order) =>
      _orders.doc(order.id).set(order.toMap());
}
