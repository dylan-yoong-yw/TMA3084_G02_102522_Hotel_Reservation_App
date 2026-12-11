import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_reservation_app/auth_page.dart';

/// Opens the Sign In screen with a fake FirebaseAuth: no internet, no keys.
Future<void> pumpAuth(WidgetTester tester, MockFirebaseAuth auth) async {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: AuthPage(auth: auth)));
}

/// A fake FirebaseAuth whose login always fails, like a wrong password.
class WrongPasswordAuth extends MockFirebaseAuth {
  @override
  Future<UserCredential> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    throw FirebaseAuthException(code: 'invalid-credential');
  }
}

Finder field(String label) => find.widgetWithText(TextFormField, label);
Finder button(String label) => find.widgetWithText(FilledButton, label);

void main() {
  group('authErrorMessage', () {
    test('gives one message for wrong login details', () {
      expect(
        authErrorMessage('invalid-credential'),
        'Email or password is incorrect.',
      );
      expect(
        authErrorMessage('wrong-password'),
        'Email or password is incorrect.',
      );
    });

    test('explains an email that is already registered', () {
      expect(
        authErrorMessage('email-already-in-use'),
        'An account already exists for that email.',
      );
    });

    test('falls back for an unknown code', () {
      expect(
        authErrorMessage('something-new'),
        'Something went wrong. Try again.',
      );
    });
  });

  testWidgets('login with empty fields shows validation errors', (
    tester,
  ) async {
    await pumpAuth(tester, MockFirebaseAuth());

    await tester.tap(button('Login'));
    await tester.pump();

    expect(find.text('Please enter your email'), findsOneWidget);
    expect(find.text('Please enter a password'), findsOneWidget);
  });

  testWidgets('sign up rejects passwords that do not match', (tester) async {
    await pumpAuth(tester, MockFirebaseAuth());

    await tester.tap(find.text('New here? Create an account'));
    await tester.pump();
    await tester.enterText(field('Email'), 'dylan@example.com');
    await tester.enterText(field('Password'), 'secret123');
    await tester.enterText(field('Confirm password'), 'secret999');
    await tester.tap(button('Create account'));
    await tester.pump();

    expect(find.text('Passwords do not match'), findsOneWidget);
  });

  testWidgets('sign up creates the account and opens the booking form', (
    tester,
  ) async {
    final auth = MockFirebaseAuth();
    await pumpAuth(tester, auth);

    await tester.tap(find.text('New here? Create an account'));
    await tester.pump();
    await tester.enterText(field('Email'), 'dylan@example.com');
    await tester.enterText(field('Password'), 'secret123');
    await tester.enterText(field('Confirm password'), 'secret123');
    await tester.tap(button('Create account'));
    await tester.pumpAndSettle();

    expect(find.text('Book a Room'), findsOneWidget);
    expect(auth.currentUser?.email, 'dylan@example.com');
  });

  testWidgets('login with wrong details shows a friendly error', (
    tester,
  ) async {
    await pumpAuth(tester, WrongPasswordAuth());

    await tester.enterText(field('Email'), 'dylan@example.com');
    await tester.enterText(field('Password'), 'wrongpass');
    await tester.tap(button('Login'));
    await tester.pump();

    expect(find.text('Email or password is incorrect.'), findsOneWidget);
    expect(find.text('Book a Room'), findsNothing);
  });

  testWidgets('login then logout returns to the Sign In screen', (
    tester,
  ) async {
    final auth = MockFirebaseAuth(
      mockUser: MockUser(uid: 'u1', email: 'dylan@example.com'),
    );
    await pumpAuth(tester, auth);

    await tester.enterText(field('Email'), 'dylan@example.com');
    await tester.enterText(field('Password'), 'secret123');
    await tester.tap(button('Login'));
    await tester.pumpAndSettle();

    expect(find.text('Book a Room'), findsOneWidget);
    expect(find.text('Signed in as dylan@example.com'), findsOneWidget);

    await tester.tap(find.byTooltip('Logout'));
    await tester.pumpAndSettle();

    expect(find.text('Sign In'), findsOneWidget);
    expect(auth.currentUser, isNull);
  });
}
