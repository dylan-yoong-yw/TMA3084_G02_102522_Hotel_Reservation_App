import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_reservation_app/ai_screen.dart';
import 'package:hotel_reservation_app/ai_service.dart';
import 'package:hotel_reservation_app/booking_form_page.dart';

import 'fake_ai_service.dart';

Future<void> pumpAi(WidgetTester t, AiService service) async {
  await t.pumpWidget(
    MaterialApp(
      home: AiScreen(service: service, retryDelay: Duration.zero),
    ),
  );
}

Future<void> ask(WidgetTester t, AiService service) async {
  await pumpAi(t, service);
  await t.enterText(find.byType(TextField), 'Hi');
  await t.tap(find.text('Ask'));
  await t.pumpAndSettle();
}

void main() {
  testWidgets('empty: shows a hint before any question', (t) async {
    await pumpAi(t, FakeAiService(answer: 'unused'));
    expect(find.text('Ask a question to begin.'), findsOneWidget);
  });

  testWidgets('success: the answer is shown', (t) async {
    await ask(t, FakeAiService(answer: 'Hello'));
    expect(find.text('Hello'), findsOneWidget);
  });

  testWidgets('error: the message and a retry button are shown', (t) async {
    await ask(t, FakeAiService(error: AiException('Boom')));
    expect(find.text('Boom'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets('timeout: the timeout message is shown', (t) async {
    await ask(
      t,
      FakeAiService(error: AiException('The AI took too long. Try again.')),
    );
    expect(find.text('The AI took too long. Try again.'), findsOneWidget);
  });

  testWidgets('rate limit: retries, then shows the message', (t) async {
    final fake = FakeAiService(error: RateLimitException());
    await ask(t, fake);
    expect(find.text('Too many requests. Wait and try again.'), findsOneWidget);
    expect(fake.calls, 4); // first try + 3 retries
  });

  testWidgets('unknown error: a safe message, no red screen', (t) async {
    await ask(t, FakeAiService(error: StateError('bug')));
    expect(find.text('Something went wrong.'), findsOneWidget);
  });

  testWidgets('empty question: asks the guest to type first', (t) async {
    final fake = FakeAiService(answer: 'unused');
    await pumpAi(t, fake);
    await t.tap(find.text('Ask'));
    await t.pump();
    expect(find.text('Type a question first.'), findsOneWidget);
    expect(fake.calls, 0);
  });

  testWidgets('loading: shows progress and locks the button', (t) async {
    final completer = Completer<String>();
    await pumpAi(t, FakeAiService(completer: completer));
    await t.enterText(find.byType(TextField), 'Hi');
    await t.tap(find.text('Ask'));
    await t.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    final button = t.widget<FilledButton>(find.byType(FilledButton));
    expect(button.onPressed, isNull);

    completer.complete('Done');
    await t.pumpAndSettle();
    expect(find.text('Done'), findsOneWidget);
  });

  testWidgets('a suggestion chip fills in the question', (t) async {
    await pumpAi(t, FakeAiService(answer: 'unused'));
    await t.tap(find.text('What can I visit near UNIMAS?'));
    await t.pump();
    final field = t.widget<TextField>(find.byType(TextField));
    expect(field.controller!.text, 'What can I visit near UNIMAS?');
  });

  testWidgets('Ask AI on the booking form opens the AI screen', (t) async {
    t.view.physicalSize = const Size(800, 2400);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(home: BookingFormPage(aiService: FakeAiService())),
    );

    await t.tap(find.byTooltip('Ask AI'));
    await t.pumpAndSettle();

    expect(find.text('Ask a question to begin.'), findsOneWidget);
  });
}
