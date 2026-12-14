import 'dart:math';

/// One document from the `hotels` collection in Firestore.
class Hotel {
  const Hotel({
    required this.id,
    required this.name,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.pricePerNight,
  });

  /// Reads a Firestore document. Numbers may be stored as int or double,
  /// so they are read as num first.
  factory Hotel.fromMap(String id, Map<String, dynamic> data) {
    return Hotel(
      id: id,
      name: data['name'] as String? ?? 'Unnamed hotel',
      address: data['address'] as String? ?? '',
      latitude: (data['latitude'] as num?)?.toDouble() ?? 0,
      longitude: (data['longitude'] as num?)?.toDouble() ?? 0,
      pricePerNight: (data['pricePerNight'] as num?)?.toInt() ?? 0,
    );
  }

  final String id;
  final String name;
  final String address;
  final double latitude;
  final double longitude;
  final int pricePerNight;
}

/// Straight-line distance in metres between two points (haversine formula).
double distanceInMeters(double lat1, double lng1, double lat2, double lng2) {
  const earthRadius = 6371000.0;
  double rad(double degrees) => degrees * pi / 180;

  final dLat = rad(lat2 - lat1);
  final dLng = rad(lng2 - lng1);
  final a =
      pow(sin(dLat / 2), 2) +
      cos(rad(lat1)) * cos(rad(lat2)) * pow(sin(dLng / 2), 2);
  return 2 * earthRadius * asin(sqrt(a));
}

/// The hotel closest to the user, or null when there are no hotels.
Hotel? nearestHotel(List<Hotel> hotels, double lat, double lng) {
  Hotel? best;
  var bestDistance = double.infinity;
  for (final hotel in hotels) {
    final d = distanceInMeters(lat, lng, hotel.latitude, hotel.longitude);
    if (d < bestDistance) {
      best = hotel;
      bestDistance = d;
    }
  }
  return best;
}

/// 850 m, or 1.2 km from 1000 m upwards.
String formatDistance(double meters) {
  if (meters < 1000) return '${meters.round()} m';
  return '${(meters / 1000).toStringAsFixed(1)} km';
}
