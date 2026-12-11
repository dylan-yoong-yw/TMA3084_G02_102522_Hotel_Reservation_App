import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_reservation_app/ai_service.dart';
import 'package:hotel_reservation_app/with_backoff.dart';

void main() {
  test('returns the answer after two rate limits', () async {
    var calls = 0;
    final result = await withBackoff(() async {
      calls++;
      if (calls < 3) throw RateLimitException();
      return 'ok';
    }, firstDelay: Duration.zero);
    expect(result, 'ok');
    expect(calls, 3);
  });

  test('gives up after the last retry', () async {
    var calls = 0;
    await expectLater(
      withBackoff(
        () async {
          calls++;
          throw RateLimitException();
        },
        retries: 2,
        firstDelay: Duration.zero,
      ),
      throwsA(isA<RateLimitException>()),
    );
    expect(calls, 3);
  });

  test('does not retry other errors', () async {
    var calls = 0;
    await expectLater(
      withBackoff(() async {
        calls++;
        throw AiException('Boom');
      }, firstDelay: Duration.zero),
      throwsA(isA<AiException>()),
    );
    expect(calls, 1);
  });
}
