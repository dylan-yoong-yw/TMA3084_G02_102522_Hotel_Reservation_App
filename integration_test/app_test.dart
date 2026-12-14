// Integration tests: run the real screens on an emulator and follow
// a guest's main flows (Lesson 11, slides 11 to 14 and 77).
//
// Run on a device:
//   flutter test integration_test/app_test.dart -d emulator-5554
//
// Firebase, GPS and Gemini are replaced by fakes, so the flows are
// repeatable and need no account, no permission dialog and no quota.
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_reservation_app/ai_service.dart';
import 'package:hotel_reservation_app/auth_page.dart';
import 'package:hotel_reservation_app/booking_form_page.dart';
import 'package:hotel_reservation_app/hotel_repository.dart';
import 'package:hotel_reservation_app/location_service.dart';
import 'package:hotel_reservation_app/reservation_repository.dart';
import 'package:integration_test/integration_test.dart';

/// The guest stands exactly at Hotel B.
class FixedLocation implements LocationService {
  @override
  Future<LocationResult> locate() async =>
      const LocationResult.found(1.4670, 110.4280);
}

class CannedAi implements AiService {
  @override
  Future<String> ask(String prompt) async =>
      'Visit the Kota Samarahan night market near UNIMAS.';
}

Future<HotelRepository> seededHotels() async {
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

BookingFormPage signedInForm(HotelRepository hotels) {
  return BookingFormPage(
    auth: MockFirebaseAuth(
      signedIn: true,
      mockUser: MockUser(uid: 'u1', email: 'guest@example.com'),
    ),
    hotels: hotels,
    location: FixedLocation(),
    aiService: CannedAi(),
  );
}

/// Scrolls the widget into view first, because a phone screen is
/// shorter than the booking form.
Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Finder field(String label) => find.widgetWithText(TextFormField, label);

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('guest signs up, books a room and sees the room list', (
    tester,
  ) async {
    final db = FakeFirebaseFirestore();
    await tester.pumpWidget(
      MaterialApp(
        home: AuthPage(
          auth: MockFirebaseAuth(),
          reservations: ReservationRepository(firestore: db),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Sign up.
    await tapVisible(tester, find.text('New here? Create an account'));
    await tester.enterText(field('Email'), 'guest@example.com');
    await tester.enterText(field('Password'), 'secret123');
    await tester.enterText(field('Confirm password'), 'secret123');
    await tapVisible(
      tester,
      find.widgetWithText(FilledButton, 'Create account'),
    );
    expect(find.text('Book a Room'), findsOneWidget);

    // Book a room.
    await tester.enterText(field('Guest name'), 'Ali Hassan');
    await tester.enterText(field('Phone number'), '0123456789');
    await tapVisible(tester, find.text('Choose check-in date'));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tapVisible(
      tester,
      find.widgetWithText(CheckboxListTile, 'I accept the hotel policy'),
    );
    await tapVisible(tester, find.text('Reserve'));

    // The room list opens and the booking is saved.
    expect(find.text('Choose Your Room'), findsOneWidget);
    final saved = await db.collection('reservations').get();
    expect(saved.docs, hasLength(1));
    expect(saved.docs.first.data()['guestName'], 'Ali Hassan');
  });

  testWidgets('guest finds the nearest hotel on the map', (tester) async {
    final hotels = await seededHotels();
    await tester.pumpWidget(MaterialApp(home: signedInForm(hotels)));
    await tester.pumpAndSettle();

    await tapVisible(tester, find.byTooltip('Hotel map'));
    expect(find.text('Hotels Near FCSIT'), findsOneWidget);
    expect(find.byTooltip('Hotel A'), findsOneWidget);
    expect(find.byTooltip('Hotel B'), findsOneWidget);

    await tester.tap(find.byTooltip('Locate me'));
    await tester.pumpAndSettle();

    expect(find.text('Nearest hotel: Hotel B, 0 m away'), findsOneWidget);
    expect(find.byTooltip('You are here'), findsOneWidget);
  });

  testWidgets('guest asks the AI concierge a question', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: signedInForm(await seededHotels())),
    );
    await tester.pumpAndSettle();

    await tapVisible(tester, find.byTooltip('Ask AI'));
    await tester.enterText(find.byType(TextField), 'What can I visit?');
    await tapVisible(tester, find.text('Ask'));

    expect(
      find.text('Visit the Kota Samarahan night market near UNIMAS.'),
      findsOneWidget,
    );
  });
}
