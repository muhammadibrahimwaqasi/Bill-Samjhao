import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/bill.dart';

/// Firestore mein bills save / load / delete.
/// Har user (anonymous login) ka data alag: users/{uid}/bills/{billId}
class BillRepository {
  BillRepository._();
  static final BillRepository instance = BillRepository._();

  FirebaseAuth get _auth => FirebaseAuth.instance;
  FirebaseFirestore get _db => FirebaseFirestore.instance;

  /// Bina signup ke anonymous login, taake har phone ka data alag rahe.
  Future<void> ensureSignedIn() async {
    if (_auth.currentUser == null) {
      await _auth.signInAnonymously();
    }
  }

  CollectionReference<Map<String, dynamic>> get _bills => _db
      .collection('users')
      .doc(_auth.currentUser!.uid)
      .collection('bills');

  Stream<List<Bill>> watchBills() => _bills
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((snap) => snap.docs.map(_fromDoc).toList());

  Future<Bill> save(Bill bill) async {
    final ref = await _bills.add({
      ...bill.toJson(),
      'createdAt': FieldValue.serverTimestamp(),
    });
    return bill.copyWith(id: ref.id);
  }

  Future<void> delete(String id) => _bills.doc(id).delete();

  Bill _fromDoc(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    final ts = data['createdAt'];
    return Bill.fromJson(
      data,
      id: doc.id,
      createdAt: ts is Timestamp ? ts.toDate() : null,
    );
  }
}
