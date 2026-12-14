import 'package:flutter/material.dart';
import 'package:free_map/free_map.dart';

import 'hotel.dart';
import 'hotel_repository.dart';
import 'location_service.dart';

/// FCSIT, UNIMAS: where the map starts (Lesson 10, slide 21).
const fcsit = LatLng(1.46829, 110.42905);

/// A MapTiler map with the hotels from Firestore, the user's position
/// and the nearest hotel.
class HotelMapPage extends StatefulWidget {
  const HotelMapPage({
    super.key,
    required this.hotels,
    required this.location,
    this.tileKey = '',
  });

  final HotelRepository hotels;
  final LocationService location;

  /// The MapTiler key. Empty in tests, so no tiles are downloaded.
  final String tileKey;

  @override
  State<HotelMapPage> createState() => _HotelMapPageState();
}

class _HotelMapPageState extends State<HotelMapPage> {
  late final MapController _map;
  List<Hotel> _hotels = [];
  bool _loading = true;
  String? _loadError;
  Hotel? _selected;
  LatLng? _user;

  @override
  void initState() {
    super.initState();
    _map = MapController();
    _loadHotels();
  }

  @override
  void dispose() {
    _map.dispose();
    super.dispose();
  }

  Future<void> _loadHotels() async {
    try {
      final hotels = await widget.hotels.fetchHotels();
      if (!mounted) return;
      setState(() {
        _hotels = hotels;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadError = 'Could not load hotels. Check your connection.';
        _loading = false;
      });
    }
  }

  void _show(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _locateMe() async {
    final result = await widget.location.locate();
    if (!mounted) return;

    final lat = result.latitude;
    final lng = result.longitude;
    if (result.status == LocationStatus.serviceOff) {
      _show('Turn on location services to use Locate me.');
      return;
    }
    if (result.status == LocationStatus.denied ||
        result.status == LocationStatus.deniedForever) {
      _show(
        'Location permission is off. '
        'Allow it in Settings to find the nearest hotel.',
      );
      return;
    }
    if (lat == null || lng == null) return;

    final here = LatLng(lat, lng);
    setState(() => _user = here);
    _map.move(here, 16);

    final nearest = nearestHotel(_hotels, lat, lng);
    if (nearest == null) {
      _show('No hotels to compare yet.');
      return;
    }
    final meters = distanceInMeters(
      lat,
      lng,
      nearest.latitude,
      nearest.longitude,
    );
    setState(() => _selected = nearest);
    _show('Nearest hotel: ${nearest.name}, ${formatDistance(meters)} away');
  }

  void _backToFcsit() => _map.move(fcsit, 15);

  void _zoom(double change) =>
      _map.move(_map.camera.center, _map.camera.zoom + change);

  void _rotate() => _map.rotate(_map.camera.rotation + 45);

  Marker _hotelMarker(Hotel hotel) {
    final selected = hotel.id == _selected?.id;
    return Marker(
      point: LatLng(hotel.latitude, hotel.longitude),
      width: 44,
      height: 44,
      child: Tooltip(
        message: hotel.name,
        child: GestureDetector(
          onTap: () => setState(() => _selected = hotel),
          child: Icon(
            Icons.hotel,
            size: selected ? 40 : 32,
            color: selected ? Colors.deepOrange : Colors.red,
          ),
        ),
      ),
    );
  }

  Widget _mapButton({
    required String tooltip,
    required IconData icon,
    required VoidCallback onPressed,
  }) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: FloatingActionButton.small(
        heroTag: null,
        tooltip: tooltip,
        onPressed: onPressed,
        child: Icon(icon),
      ),
    );
  }

  Widget _infoCard() {
    final selected = _selected;
    final scheme = Theme.of(context).colorScheme;
    final String title;
    final String subtitle;
    if (_loading) {
      title = 'Loading hotels...';
      subtitle = '';
    } else if (_loadError != null) {
      title = _loadError!;
      subtitle = '';
    } else if (selected == null) {
      title = 'Tap a hotel or press Locate me';
      subtitle = '${_hotels.length} hotels near FCSIT';
    } else {
      title = selected.name;
      subtitle =
          'RM ${selected.pricePerNight} per night'
          '${selected.address.isEmpty ? '' : ' · ${selected.address}'}';
    }

    return Card(
      margin: const EdgeInsets.all(12),
      color: scheme.primaryContainer,
      child: ListTile(
        leading: Icon(Icons.hotel, color: scheme.primary),
        title: Text(title),
        subtitle: subtitle.isEmpty ? null : Text(subtitle),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = _user;

    return Scaffold(
      appBar: AppBar(title: const Text('Hotels Near FCSIT')),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _map,
            options: const MapOptions(
              initialCenter: fcsit,
              initialZoom: 15,
              minZoom: 10,
              maxZoom: 19,
            ),
            children: [
              if (widget.tileKey.isNotEmpty)
                TileLayer(
                  urlTemplate:
                      'https://api.maptiler.com/maps/openstreetmap/{z}/{x}/{y}.jpg'
                      '?key=${widget.tileKey}',
                  userAgentPackageName: 'com.example.hotel_reservation_app',
                ),
              MarkerLayer(
                rotate: true,
                markers: [
                  const Marker(
                    point: fcsit,
                    width: 44,
                    height: 44,
                    child: Tooltip(
                      message: 'FCSIT, UNIMAS',
                      child: Icon(Icons.school, size: 36, color: Colors.indigo),
                    ),
                  ),
                  for (final hotel in _hotels) _hotelMarker(hotel),
                  if (user != null)
                    Marker(
                      point: user,
                      width: 28,
                      height: 28,
                      child: const Tooltip(
                        message: 'You are here',
                        child: Icon(
                          Icons.my_location,
                          size: 24,
                          color: Colors.blue,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
          if (widget.tileKey.isEmpty)
            const Align(
              alignment: Alignment.topCenter,
              child: Card(
                child: Padding(
                  padding: EdgeInsets.all(8),
                  child: Text(
                    'Map key missing: run with --dart-define-from-file=.env',
                  ),
                ),
              ),
            ),
          const Align(
            alignment: Alignment.bottomLeft,
            child: Padding(
              padding: EdgeInsets.only(left: 8, bottom: 92),
              child: Text(
                '© MapTiler © OpenStreetMap contributors',
                style: TextStyle(fontSize: 10),
              ),
            ),
          ),
          Align(alignment: Alignment.bottomCenter, child: _infoCard()),
          // Map buttons, top right, inside the map area.
          Positioned(
            top: 4,
            right: 12,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _mapButton(
                  tooltip: 'Locate me',
                  icon: Icons.my_location,
                  onPressed: _locateMe,
                ),
                _mapButton(
                  tooltip: 'Back to FCSIT',
                  icon: Icons.school,
                  onPressed: _backToFcsit,
                ),
                _mapButton(
                  tooltip: 'Zoom in',
                  icon: Icons.add,
                  onPressed: () => _zoom(1),
                ),
                _mapButton(
                  tooltip: 'Zoom out',
                  icon: Icons.remove,
                  onPressed: () => _zoom(-1),
                ),
                _mapButton(
                  tooltip: 'Rotate 45°',
                  icon: Icons.rotate_right,
                  onPressed: _rotate,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
