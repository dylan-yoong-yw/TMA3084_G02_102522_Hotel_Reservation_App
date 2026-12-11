import 'ai_service.dart';

/// Runs [task]. On a rate limit it waits, then tries again, doubling the
/// wait each time (1 s, 2 s, 4 s). After [retries] extra tries it gives up.
Future<T> withBackoff<T>(
  Future<T> Function() task, {
  int retries = 3,
  Duration firstDelay = const Duration(seconds: 1),
}) async {
  var delay = firstDelay;
  for (var attempt = 0; ; attempt++) {
    try {
      return await task();
    } on RateLimitException {
      if (attempt >= retries) rethrow;
      await Future<void>.delayed(delay);
      delay *= 2;
    }
  }
}
