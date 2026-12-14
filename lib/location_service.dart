import 'package:geolocator/geolocator.dart';

enum LocationStatus { found, serviceOff, denied, deniedForever }

/// The result of asking for the user's position.
class LocationResult {
  const LocationResult.found(double this.latitude, double this.longitude)
    : status = LocationStatus.found;

  const LocationResult.failed(this.status) : latitude = null, longitude = null;

  final LocationStatus status;
  final double? latitude;
  final double? longitude;
}

/// One contract for getting the position. The app uses the GPS,
/// tests use a fake, so no test needs a device or a permission dialog.
abstract class LocationService {
  Future<LocationResult> locate();
}

/// Reads the real GPS with geolocator (Lesson 10, slide 26).
class GeolocatorLocationService implements LocationService {
  @override
  Future<LocationResult> locate() async {
    final enabled = await Geolocator.isLocationServiceEnabled();
    if (!enabled) {
      return const LocationResult.failed(LocationStatus.serviceOff);
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      return const LocationResult.failed(LocationStatus.denied);
    }
    if (permission == LocationPermission.deniedForever) {
      return const LocationResult.failed(LocationStatus.deniedForever);
    }

    final position = await Geolocator.getCurrentPosition();
    return LocationResult.found(position.latitude, position.longitude);
  }
}
