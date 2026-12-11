import 'package:flutter/material.dart';

import 'ai_service.dart';
import 'with_backoff.dart';

enum AiStatus { empty, loading, success, error }

/// Ask the hotel's AI concierge a question.
/// Four states: empty, loading, success and error.
class AiScreen extends StatefulWidget {
  const AiScreen({
    super.key,
    required this.service,
    this.retryDelay = const Duration(seconds: 1),
  });

  final AiService service;

  /// First wait after a rate limit. Tests set it to zero.
  final Duration retryDelay;

  @override
  State<AiScreen> createState() => _AiScreenState();
}

class _AiScreenState extends State<AiScreen> {
  final _prompt = TextEditingController();
  AiStatus _status = AiStatus.empty;
  String _answer = '';
  String _error = '';

  static const _suggestions = [
    'What can I visit near UNIMAS?',
    'Is the breakfast worth adding?',
  ];

  @override
  void dispose() {
    _prompt.dispose();
    super.dispose();
  }

  Future<void> _ask() async {
    final question = _prompt.text.trim();
    if (question.isEmpty) {
      _fail('Type a question first.');
      return;
    }

    setState(() => _status = AiStatus.loading);
    try {
      final answer = await withBackoff(
        () => widget.service.ask(question),
        firstDelay: widget.retryDelay,
      );
      if (!mounted) return;
      setState(() {
        _answer = answer;
        _status = AiStatus.success;
      });
    } on AiException catch (e) {
      _fail(e.message);
    } catch (_) {
      _fail('Something went wrong.');
    }
  }

  void _fail(String message) {
    if (!mounted) return;
    setState(() {
      _error = message;
      _status = AiStatus.error;
    });
  }

  Widget _body(ColorScheme scheme) {
    return switch (_status) {
      AiStatus.empty => const Text(
        'Ask a question to begin.',
        textAlign: TextAlign.center,
      ),
      AiStatus.loading => const Column(
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 12),
          Text('Thinking...'),
        ],
      ),
      AiStatus.success => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: scheme.primaryContainer,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(_answer),
      ),
      AiStatus.error => Column(
        children: [
          Text(
            _error,
            textAlign: TextAlign.center,
            style: TextStyle(color: scheme.error),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _ask,
            icon: const Icon(Icons.refresh),
            label: const Text('Try again'),
          ),
        ],
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final loading = _status == AiStatus.loading;

    return Scaffold(
      appBar: AppBar(title: const Text('Ask AI')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.auto_awesome, color: scheme.primary),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text('Ask our AI concierge about your stay'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _prompt,
              enabled: !loading,
              minLines: 1,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Your question',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final s in _suggestions)
                  ActionChip(
                    label: Text(s),
                    onPressed: loading ? null : () => _prompt.text = s,
                  ),
              ],
            ),
            const SizedBox(height: 8),
            FilledButton(
              // Locked while a request runs, so the guest cannot spam it.
              onPressed: loading ? null : _ask,
              child: Text(loading ? 'Asking...' : 'Ask'),
            ),
            const SizedBox(height: 24),
            _body(scheme),
          ],
        ),
      ),
    );
  }
}
