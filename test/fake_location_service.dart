import 'package:hotel_reservation_app/location_service.dart';

/// A fake GPS: returns whatever result the test gives it.
class FakeLocationService implements LocationService {
  FakeLocationService(this.result);

  final LocationResult result;
  int calls = 0;

  @override
  Future<LocationResult> locate() async {
    calls++;
    return result;
  }
}
