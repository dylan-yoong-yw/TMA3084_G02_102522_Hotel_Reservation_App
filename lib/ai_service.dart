/// One contract for every AI service. The screen only knows this class,
/// so the app can use Gemini and the tests can use a fake.
abstract class AiService {
  Future<String> ask(String prompt);
}

/// A failure the screen can show to the guest.
class AiException implements Exception {
  AiException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Too many requests: wait, then try again.
class RateLimitException extends AiException {
  RateLimitException() : super('Too many requests. Wait and try again.');
}
