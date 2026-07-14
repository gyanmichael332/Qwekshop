// cart_service.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class CartService {
  final _db = FirebaseFirestore.instance;

  Future<void> clearCart(String uid) async {
    final cartRef = FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('cart');

    final snapshot = await cartRef.get();
    final batch = FirebaseFirestore.instance.batch();
    for (var doc in snapshot.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }



  Stream<QuerySnapshot> getCartStream(String userId) =>
      _db.collection('users').doc(userId).collection('cart').snapshots();

  Future<void> addToCart(BuildContext context, String userId, Map<String, dynamic> product) async {
    await _db
        .collection('users')
        .doc(userId)
        .collection('cart')
        .doc(product['id']) // you can still use productId as docId when adding
        .set(product, SetOptions(merge: true));
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Added to cart')));
  }

  Future<void> updateQuantity(String uid, String docId, int newQuantity) async {
    await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('cart')
        .doc(docId)
        .update({'quantity': newQuantity});
  }

  Future<void> removeFromCart(String userId, String cartDocId) async {
    await _db.collection('users').doc(userId).collection('cart').doc(cartDocId).delete();
  }
}


/// ─── CartService — required methods for the enhanced Carts screen ─────────────
/// Add these methods to your existing CartService class in carts.dart

// 1. Update quantity of an item

// 2. Remove a single item


// 3. Clear entire cart

