import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_reservation_app/hotel.dart';
import 'package:hotel_reservation_app/hotel_repository.dart';

const a = Hotel(
  id: 'a',
  name: 'Hotel A',
  address: '',
  latitude: 1.4690,
  longitude: 110.4300,
  pricePerNight: 150,
);
const b = Hotel(
  id: 'b',
  name: 'Hotel B',
  address: '',
  latitude: 1.4600,
  longitude: 110.4200,
  pricePerNight: 120,
);

void main() {
  group('Hotel.fromMap', () {
    test('reads every field', () {
      final hotel = Hotel.fromMap('h1', {
        'name': 'Roxy',
        'address': 'Kota Samarahan',
        'latitude': 1.46,
        'longitude': 110.42,
        'pricePerNight': 150,
      });
      expect(hotel.id, 'h1');
      expect(hotel.name, 'Roxy');
      expect(hotel.latitude, 1.46);
      expect(hotel.longitude, 110.42);
      expect(hotel.pricePerNight, 150);
    });

    test('accepts whole numbers for coordinates', () {
      final hotel = Hotel.fromMap('h2', {'latitude': 1, 'longitude': 110});
      expect(hotel.latitude, 1.0);
      expect(hotel.longitude, 110.0);
    });

    test('fills in safe defaults for missing fields', () {
      final hotel = Hotel.fromMap('h3', {});
      expect(hotel.name, 'Unnamed hotel');
      expect(hotel.address, '');
      expect(hotel.pricePerNight, 0);
    });
  });

  group('distance', () {
    test('is zero for the same point', () {
      expect(distanceInMeters(1.46, 110.42, 1.46, 110.42), 0);
    });

    test('one hundredth of a degree of latitude is about 1.1 km', () {
      final d = distanceInMeters(1.46, 110.42, 1.47, 110.42);
      expect(d, closeTo(1112, 5));
    });

    test('is formatted in metres below 1 km and in km above', () {
      expect(formatDistance(850.4), '850 m');
      expect(formatDistance(1234), '1.2 km');
    });
  });

  group('nearestHotel', () {
    test('picks the closest hotel', () {
      expect(nearestHotel([a, b], 1.4601, 110.4201), b);
      expect(nearestHotel([a, b], 1.4689, 110.4299), a);
    });

    test('returns null when there are no hotels', () {
      expect(nearestHotel([], 1.46, 110.42), isNull);
    });
  });

  test('HotelRepository reads the hotels collection', () async {
    final db = FakeFirebaseFirestore();
    await db.collection('hotels').add({
      'name': 'Roxy',
      'address': 'Kota Samarahan',
      'latitude': 1.4650,
      'longitude': 110.4270,
      'pricePerNight': 150,
    });

    final hotels = await HotelRepository(firestore: db).fetchHotels();

    expect(hotels, hasLength(1));
    expect(hotels.first.name, 'Roxy');
    expect(hotels.first.latitude, 1.4650);
  });
}
