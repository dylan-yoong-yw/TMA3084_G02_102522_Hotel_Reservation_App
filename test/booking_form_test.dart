// REQ-12: a guest can reserve a room only after entering valid details.
// One widget test per acceptance criterion (AC1 to AC5).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_reservation_app/booking_form_page.dart';

const nameRequired = 'Please enter your name';
const nameTooShort = 'Name must have at least 3 characters';
const phoneRequired = 'Please enter your phone number';
const phoneInvalid = 'Use 10 or 11 digits, numbers only';
const dateRequired = 'Choose a check-in date';
const policyRequired = 'Please accept the hotel policy';
const roomScreenTitle = 'Choose Your Room';

/// Opens the booking form on a tall surface so every widget is on screen.
Future<void> openBookingForm(WidgetTester tester) async {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const MaterialApp(home: BookingFormPage()));
}

/// The text field whose label is [label].
Finder fieldLabelled(String label) => find.widgetWithText(TextFormField, label);

/// [message] shown inside the text field labelled [label] (its error line).
Finder errorUnder(String label, String message) =>
    find.descendant(of: fieldLabelled(label), matching: find.text(message));

Future<void> tapReserve(WidgetTester tester) async {
  await tester.tap(find.text('Reserve'));
  await tester.pump();
}

void main() {
  testWidgets(
    'AC1: tapping Reserve on an empty form shows errors for name, phone, '
    'check-in date, and policy',
    (tester) async {
      await openBookingForm(tester);

      await tapReserve(tester);

      expect(errorUnder('Guest name', nameRequired), findsOneWidget);
      expect(errorUnder('Phone number', phoneRequired), findsOneWidget);
      expect(find.text(dateRequired), findsOneWidget);
      expect(find.text(policyRequired), findsOneWidget);
      expect(find.text(roomScreenTitle), findsNothing);
    },
  );

  testWidgets('AC2: a phone number with fewer than 10 digits shows '
      '"Use 10 or 11 digits, numbers only"', (tester) async {
    await openBookingForm(tester);

    await tester.enterText(fieldLabelled('Phone number'), '012345678');
    await tapReserve(tester);

    expect(errorUnder('Phone number', phoneInvalid), findsOneWidget);
  });

  testWidgets('AC3: a name with fewer than 3 characters shows '
      '"Name must have at least 3 characters"', (tester) async {
    await openBookingForm(tester);

    await tester.enterText(fieldLabelled('Guest name'), 'Al');
    await tapReserve(tester);

    expect(errorUnder('Guest name', nameTooShort), findsOneWidget);
  });

  testWidgets(
    'AC4: valid name, phone, check-in date, and accepted policy open the '
    'Choose Your Room screen',
    (tester) async {
      await openBookingForm(tester);

      await tester.enterText(fieldLabelled('Guest name'), 'Ali Hassan');
      await tester.enterText(fieldLabelled('Phone number'), '0123456789');

      await tester.tap(find.text('Choose check-in date'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      // Fix 1: find the policy box by its label, not by its type.
      await tester.tap(
        find.widgetWithText(CheckboxListTile, 'I accept the hotel policy'),
      );
      await tester.pump();

      expect(find.text(roomScreenTitle), findsNothing);

      await tester.tap(find.text('Reserve'));
      await tester.pumpAndSettle();

      expect(find.text(roomScreenTitle), findsOneWidget);
      // Fix 2: the guest sees the booking confirmation.
      expect(find.text('Booking saved for Ali Hassan'), findsOneWidget);
    },
  );

  testWidgets(
    'AC5: typing a valid name removes the error under the name field',
    (tester) async {
      await openBookingForm(tester);

      await tapReserve(tester);
      expect(errorUnder('Guest name', nameRequired), findsOneWidget);

      await tester.enterText(fieldLabelled('Guest name'), 'Ali Hassan');
      await tester.pump();

      expect(errorUnder('Guest name', nameRequired), findsNothing);
      expect(errorUnder('Guest name', nameTooShort), findsNothing);
    },
  );
}
