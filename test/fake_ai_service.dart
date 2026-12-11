import 'dart:async';

import 'package:hotel_reservation_app/ai_service.dart';

/// A fake AI: no keys, no internet. Used in tests and CI.
class FakeAiService implements AiService {
  FakeAiService({this.answer = '', this.error, this.completer});

  final String answer;
  final Object? error;

  /// When set, the answer waits until the test completes it.
  final Completer<String>? completer;

  int calls = 0;

  @override
  Future<String> ask(String prompt) async {
    calls++;
    final pending = completer;
    if (pending != null) return pending.future;
    if (error != null) throw error!;
    return answer;
  }
}
