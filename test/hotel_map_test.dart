import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_reservation_app/booking_form_page.dart';
import 'package:hotel_reservation_app/hotel.dart';
import 'package:hotel_reservation_app/hotel_map_page.dart';
import 'package:hotel_reservation_app/hotel_repository.dart';
import 'package:hotel_reservation_app/location_service.dart';

import 'fake_location_service.dart';

/// Two hotels close to FCSIT, so both markers are on screen.
Future<HotelRepository> fakeHotels() async {
  final db = FakeFirebaseFirestore();
  await db.collection('hotels').add({
    'name': 'Hotel A',
    'address': 'Jalan A',
    'latitude': 1.4690,
    'longitude': 110.4300,
    'pricePerNight': 150,
  });
  await db.collection('hotels').add({
    'name': 'Hotel B',
    'address': 'Jalan B',
    'latitude': 1.4670,
    'longitude': 110.4280,
    'pricePerNight': 120,
  });
  return HotelRepository(firestore: db);
}

/// A repository whose read always fails, like having no internet.
class FailingHotels extends HotelRepository {
  @override
  Future<List<Hotel>> fetchHotels() async => throw Exception('offline');
}

Future<void> pumpMap(
  WidgetTester tester, {
  required HotelRepository hotels,
  LocationService? location,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: HotelMapPage(
        hotels: hotels,
        location:
            location ??
            FakeLocationService(
              const LocationResult.failed(LocationStatus.denied),
            ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the map starts at FCSIT and shows the hotel markers', (
    tester,
  ) async {
    await pumpMap(tester, hotels: await fakeHotels());

    expect(find.text('Hotels Near FCSIT'), findsOneWidget);
    expect(find.byTooltip('FCSIT, UNIMAS'), findsOneWidget);
    expect(find.byTooltip('Hotel A'), findsOneWidget);
    expect(find.byTooltip('Hotel B'), findsOneWidget);
    expect(find.text('2 hotels near FCSIT'), findsOneWidget);
  });

  testWidgets('every map button has a tooltip and can be pressed', (
    tester,
  ) async {
    await pumpMap(tester, hotels: await fakeHotels());

    for (final tip in ['Back to FCSIT', 'Zoom in', 'Zoom out', 'Rotate 45°']) {
      expect(find.byTooltip(tip), findsOneWidget);
      await tester.tap(find.byTooltip(tip));
      await tester.pumpAndSettle();
    }
    expect(find.byTooltip('Locate me'), findsOneWidget);
  });

  testWidgets('tapping a hotel marker shows its name and price', (
    tester,
  ) async {
    await pumpMap(tester, hotels: await fakeHotels());

    await tester.tap(find.byTooltip('Hotel B'));
    // The map waits briefly to see if this is a double tap (zoom).
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    expect(find.text('Hotel B'), findsOneWidget);
    expect(find.text('RM 120 per night · Jalan B'), findsOneWidget);
  });

  testWidgets('Locate me shows the nearest hotel and its distance', (
    tester,
  ) async {
    await pumpMap(
      tester,
      hotels: await fakeHotels(),
      location: FakeLocationService(
        const LocationResult.found(1.4670, 110.4280),
      ),
    );

    await tester.tap(find.byTooltip('Locate me'));
    await tester.pumpAndSettle();

    expect(find.text('Nearest hotel: Hotel B, 0 m away'), findsOneWidget);
    expect(find.byTooltip('You are here'), findsOneWidget);
    expect(find.text('RM 120 per night · Jalan B'), findsOneWidget);
  });

  testWidgets('Locate me asks to turn on location services when they are off', (
    tester,
  ) async {
    await pumpMap(
      tester,
      hotels: await fakeHotels(),
      location: FakeLocationService(
        const LocationResult.failed(LocationStatus.serviceOff),
      ),
    );

    await tester.tap(find.byTooltip('Locate me'));
    await tester.pumpAndSettle();

    expect(
      find.text('Turn on location services to use Locate me.'),
      findsOneWidget,
    );
  });

  for (final status in [LocationStatus.denied, LocationStatus.deniedForever]) {
    testWidgets('Locate me explains when permission is ${status.name}', (
      tester,
    ) async {
      final location = FakeLocationService(LocationResult.failed(status));
      await pumpMap(tester, hotels: await fakeHotels(), location: location);

      await tester.tap(find.byTooltip('Locate me'));
      await tester.pumpAndSettle();

      expect(location.calls, 1);
      expect(
        find.text(
          'Location permission is off. '
          'Allow it in Settings to find the nearest hotel.',
        ),
        findsOneWidget,
      );
      expect(find.byTooltip('You are here'), findsNothing);
      expect(find.text('2 hotels near FCSIT'), findsOneWidget);
    });
  }

  testWidgets('a failed hotel load shows a message', (tester) async {
    await pumpMap(tester, hotels: FailingHotels());

    expect(
      find.text('Could not load hotels. Check your connection.'),
      findsOneWidget,
    );
  });

  testWidgets('Hotel map on the booking form opens the map', (tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final hotels = await fakeHotels();
    await tester.pumpWidget(
      MaterialApp(
        home: BookingFormPage(
          hotels: hotels,
          location: FakeLocationService(
            const LocationResult.failed(LocationStatus.denied),
          ),
        ),
      ),
    );

    await tester.tap(find.byTooltip('Hotel map'));
    await tester.pumpAndSettle();

    expect(find.text('Hotels Near FCSIT'), findsOneWidget);
  });
}
