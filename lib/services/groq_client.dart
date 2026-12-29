import 'dart:convert';

import 'package:http/http.dart' as http;

/// Groq chat-completions client. Sends text, gets schema-constrained JSON
/// back, using the user's own key.
class GroqException implements Exception {
  final String message;
  GroqException(this.message);
  @override
  String toString() => message;
}

class GroqClient {
  static const _endpoint = 'https://api.groq.com/openai/v1/chat/completions';
  static const model = 'openai/gpt-oss-20b';

  Future<Map<String, dynamic>> structured({
    required String apiKey,
    required String system,
    required String user,
    required String name,
    required Map<String, dynamic> schema,
    required int maxTokens,
    String? reasoningEffort,
  }) async {
    http.Response res;
    try {
      res = await http
          .post(
            Uri.parse(_endpoint),
            headers: {
              'Authorization': 'Bearer ${apiKey.trim()}',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'model': model,
              'max_completion_tokens': maxTokens,
              'reasoning_effort': ?reasoningEffort,
              'messages': [
                {'role': 'system', 'content': system},
                {'role': 'user', 'content': user},
              ],
              'response_format': {
                'type': 'json_schema',
                'json_schema': {'name': name, 'strict': true, 'schema': schema},
              },
            }),
          )
          .timeout(const Duration(seconds: 90));
    } catch (e) {
      throw GroqException('Cannot reach Groq. Check your connection and try again.');
    }

    if (res.statusCode == 429) {
      throw GroqException('The AI service is busy right now. Please try again in a few minutes.');
    }
    if (res.statusCode < 200 || res.statusCode >= 300) {
      String detail = 'The AI service returned an error. Please try again.';
      try {
        final body = jsonDecode(res.body);
        String? msg;
        if (body is Map) {
          final err = body['error'];
          if (err is Map) msg = err['message'] as String?;
        }
        if (msg != null && msg.isNotEmpty) detail = msg;
      } catch (_) {}
      throw GroqException(detail);
    }

    final body = jsonDecode(res.body);
    final content = (body['choices']?[0]?['message']?['content'] as String? ?? '').trim();
    return _jsonFromText(content);
  }

  /// Parses JSON from a model response, tolerating ```json fences / stray prose.
  Map<String, dynamic> _jsonFromText(String raw) {
    var text = raw.trim();
    if (text.startsWith('```')) {
      final firstNewline = text.indexOf('\n');
      text = firstNewline != -1 ? text.substring(firstNewline + 1) : text;
      if (text.endsWith('```')) text = text.substring(0, text.length - 3);
      text = text.trim();
      if (text.startsWith('json')) text = text.substring(4).trim();
    }
    try {
      return jsonDecode(text) as Map<String, dynamic>;
    } catch (_) {
      for (final pair in [
        ['[', ']'],
        ['{', '}'],
      ]) {
        final start = text.indexOf(pair[0]);
        final end = text.lastIndexOf(pair[1]);
        if (start != -1 && end > start) {
          try {
            final decoded = jsonDecode(text.substring(start, end + 1));
            // A top-level array (from a "[" match) isn't valid here; callers
            // expect an object, so only accept the "{"/"}" recovery branch.
            if (decoded is Map<String, dynamic>) return decoded;
          } catch (_) {}
        }
      }
      throw GroqException('Could not read the AI response. Please try again.');
    }
  }
}
