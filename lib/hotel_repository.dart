import 'package:cloud_firestore/cloud_firestore.dart';

import 'hotel.dart';

/// Reads hotels from the `hotels` collection in Cloud Firestore.
/// Tests pass a FakeFirebaseFirestore.
class HotelRepository {
  HotelRepository({this.firestore});

  /// Leave null in the app to use the real Firestore.
  final FirebaseFirestore? firestore;

  FirebaseFirestore get _db => firestore ?? FirebaseFirestore.instance;

  Future<List<Hotel>> fetchHotels() async {
    final snapshot = await _db.collection('hotels').get();
    return [for (final doc in snapshot.docs) Hotel.fromMap(doc.id, doc.data())];
  }
}
