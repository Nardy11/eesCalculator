import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:ees_calculator/Back%20End/Models/products.dart';

/// Reads and writes the `Products` collection. The document ID is the product
/// code. Errors are passed on so that each page can offer a retry.
class ProductService {
  static const String collectionName = 'Products';

  // Looked up on use, because Firebase starts after the app does.
  CollectionReference<Map<String, dynamic>> get _products =>
      FirebaseFirestore.instance.collection(collectionName);

  Future<List<Products>> getAllProducts() async {
    final snapshot = await _products.get();
    return [
      for (final doc in snapshot.docs) Products.fromMap(doc.data(), doc.id),
    ];
  }

  Future<Products?> getProductById(String productId) async {
    final doc = await _products.doc(productId).get();
    final data = doc.data();
    return data == null ? null : Products.fromMap(data, doc.id);
  }

  /// Creates the product, or replaces the one with the same code.
  Future<void> saveProduct(Products product) =>
      _products.doc(product.id).set(product.toMap());
}
