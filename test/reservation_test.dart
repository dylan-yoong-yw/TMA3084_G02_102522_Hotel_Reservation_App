import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_reservation_app/booking_form_page.dart';
import 'package:hotel_reservation_app/reservation_repository.dart';
import 'package:hotel_reservation_app/room_type.dart';

/// A repository whose save always fails, like Firestore being offline.
class FailingRepository extends ReservationRepository {
  @override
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
    throw FirebaseException(plugin: 'cloud_firestore', code: 'unavailable');
  }
}

final signedInAuth = MockFirebaseAuth(
  signedIn: true,
  mockUser: MockUser(uid: 'u1', email: 'dylan@example.com'),
);

Future<void> pumpForm(
  WidgetTester tester,
  ReservationRepository reservations,
) async {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: BookingFormPage(auth: signedInAuth, reservations: reservations),
    ),
  );
}

Future<void> fillValidForm(WidgetTester tester) async {
  await tester.enterText(
    find.widgetWithText(TextFormField, 'Guest name'),
    'Ali Hassan',
  );
  await tester.enterText(
    find.widgetWithText(TextFormField, 'Phone number'),
    '0123456789',
  );
  await tester.tap(find.text('Choose check-in date'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
  await tester.tap(
    find.widgetWithText(CheckboxListTile, 'I accept the hotel policy'),
  );
  await tester.pump();
}

void main() {
  test('addReservation writes one document to reservations', () async {
    final db = FakeFirebaseFirestore();
    final repo = ReservationRepository(firestore: db);

    final id = await repo.addReservation(
      uid: 'u1',
      email: 'dylan@example.com',
      guestName: 'Ali Hassan',
      phone: '0123456789',
      checkIn: DateTime(2026, 12, 20),
      guests: 2,
      room: RoomPreference.double,
      breakfast: true,
      pricePerNight: 230,
    );

    final doc = await db.collection('reservations').doc(id).get();
    expect(doc.exists, isTrue);
    expect(doc.data()!['guestName'], 'Ali Hassan');
    expect(doc.data()!['room'], 'double');
    expect(doc.data()!['pricePerNight'], 230);
  });

  testWidgets('a valid booking is saved to Firestore with the user ID', (
    tester,
  ) async {
    final db = FakeFirebaseFirestore();
    await pumpForm(tester, ReservationRepository(firestore: db));

    await fillValidForm(tester);
    await tester.tap(find.text('Reserve'));
    await tester.pumpAndSettle();

    expect(find.text('Choose Your Room'), findsOneWidget);
    final saved = await db.collection('reservations').get();
    expect(saved.docs, hasLength(1));
    expect(saved.docs.first.data()['uid'], 'u1');
    expect(saved.docs.first.data()['email'], 'dylan@example.com');
  });

  testWidgets('a failed save shows a message and stays on the form', (
    tester,
  ) async {
    await pumpForm(tester, FailingRepository());

    await fillValidForm(tester);
    await tester.tap(find.text('Reserve'));
    await tester.pumpAndSettle();

    expect(
      find.text('Could not save your booking. Try again.'),
      findsOneWidget,
    );
    expect(find.text('Choose Your Room'), findsNothing);
  });
}
