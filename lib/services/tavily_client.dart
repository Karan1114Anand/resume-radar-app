import 'dart:convert';

import 'package:http/http.dart' as http;

/// Direct port of `backend/services/search.py`. Runs Tavily searches straight
/// from the device using the user's own key — no server in between.
class SearchResult {
  final String title;
  final String url;
  final String snippet;
  const SearchResult({required this.title, required this.url, required this.snippet});
}

class TavilyClient {
  static const _endpoint = 'https://api.tavily.com/search';

  /// One Tavily search. Best-effort: returns [] on any failure, never throws
  /// — mirrors the backend, since search results feed a ranking prompt that
  /// tolerates fewer hits, not a hard requirement.
  Future<List<SearchResult>> search(String apiKey, String query, {int maxResults = 8}) async {
    final key = apiKey.trim();
    if (key.isEmpty) return [];
    try {
      final res = await http
          .post(
            Uri.parse(_endpoint),
            headers: {'Authorization': 'Bearer $key', 'Content-Type': 'application/json'},
            body: jsonEncode({
              'query': query,
              'max_results': maxResults.clamp(1, 20),
              'search_depth': 'basic',
              'include_answer': false,
              'include_raw_content': false,
            }),
          )
          .timeout(const Duration(seconds: 20));
      if (res.statusCode < 200 || res.statusCode >= 300) return [];
      final body = jsonDecode(res.body);
      final rows = (body['results'] as List?) ?? [];
      final results = <SearchResult>[];
      for (final row in rows) {
        final url = (row['url'] as String? ?? '').trim();
        if (url.isEmpty) continue;
        results.add(SearchResult(
          title: (row['title'] as String? ?? '').trim(),
          url: url,
          snippet: (row['content'] as String? ?? '').trim(),
        ));
      }
      return results;
    } catch (_) {
      return [];
    }
  }

  /// Fans out several queries in parallel, de-duplicates by URL, preserves order.
  Future<List<SearchResult>> searchMany(String apiKey, List<String> queries, {int perQuery = 6}) async {
    final batches = await Future.wait(queries.map((q) => search(apiKey, q, maxResults: perQuery)));
    final seen = <String>{};
    final merged = <SearchResult>[];
    for (final batch in batches) {
      for (final item in batch) {
        if (seen.contains(item.url)) continue;
        seen.add(item.url);
        merged.add(item);
      }
    }
    return merged;
  }

  /// Renders results as a compact numbered block for an LLM prompt.
  String asContext(List<SearchResult> results, {int limit = 16, int snippetChars = 220}) {
    if (results.isEmpty) return '(no search results)';
    final lines = <String>[];
    for (var i = 0; i < results.length && i < limit; i++) {
      final r = results[i];
      final snippet = r.snippet.length > snippetChars ? r.snippet.substring(0, snippetChars) : r.snippet;
      lines.add('[${i + 1}] ${r.title}\n${r.url}\n${snippet.trimRight()}');
    }
    return lines.join('\n\n');
  }
}
