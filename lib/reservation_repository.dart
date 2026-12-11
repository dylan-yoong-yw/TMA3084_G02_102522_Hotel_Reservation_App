import 'package:cloud_firestore/cloud_firestore.dart';

import 'room_type.dart';

/// Saves bookings to the `reservations` collection in Cloud Firestore.
///
/// The app uses the real Firestore. Tests pass a FakeFirebaseFirestore,
/// so CI needs no Firebase project, no keys and no internet.
class ReservationRepository {
  ReservationRepository({this.firestore});

  /// Leave null in the app to use the real Firestore.
  final FirebaseFirestore? firestore;

  // Read lazily, so creating a repository never touches Firebase.
  FirebaseFirestore get _db => firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _reservations =>
      _db.collection('reservations');

  /// Adds one booking and returns its new document ID.
  Future<String> addReservation({
    required String uid,
    required String email,
    required String guestName,
    required String phone,
    required DateTime checkIn,
    required int guests,
    required RoomPreference room,
    required bool breakfast,
    required int pricePerNight,
  }) async {
    final doc = await _reservations.add({
      'uid': uid,
      'email': email,
      'guestName': guestName,
      'phone': phone,
      'checkIn': Timestamp.fromDate(checkIn),
      'guests': guests,
      'room': room.name,
      'breakfast': breakfast,
      'pricePerNight': pricePerNight,
      'createdAt': FieldValue.serverTimestamp(),
    });
    return doc.id;
  }
}
