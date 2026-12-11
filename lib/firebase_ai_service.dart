import 'dart:async';

import 'package:firebase_ai/firebase_ai.dart';

import 'ai_service.dart';

/// The Gemini model to call. If the console says this model is not
/// available, change it to a model listed in Firebase AI Logic.
const geminiModel = 'gemini-3.8-flash';

/// Calls Gemini through Firebase AI Logic. No API key is in the app:
/// Firebase handles access, and App Check blocks other apps.
class FirebaseAiService implements AiService {
  FirebaseAiService({
    this.model = geminiModel,
    this.timeout = const Duration(seconds: 20),
  });

  final String model;
  final Duration timeout;

  // Created on the first question, so opening the screen never fails.
  late final GenerativeModel _model = FirebaseAI.googleAI().generativeModel(
    model: model,
    systemInstruction: Content.system(
      'You are the friendly concierge of Riverside Stay, a hotel near '
      'UNIMAS in Kota Samarahan, Sarawak. Answer in under 120 words.',
    ),
  );

  @override
  Future<String> ask(String prompt) async {
    try {
      final response = await _model
          .generateContent([Content.text(prompt)])
          .timeout(timeout);
      final text = response.text?.trim() ?? '';
      if (text.isEmpty) {
        throw AiException('No answer. Try asking another way.');
      }
      return text;
    } on TimeoutException {
      throw AiException('The AI took too long. Try again.');
    } on QuotaExceeded {
      throw RateLimitException();
    } on FirebaseAIException catch (e) {
      throw AiException(e.message);
    }
  }
}
