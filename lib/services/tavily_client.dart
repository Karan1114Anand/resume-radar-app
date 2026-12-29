import 'dart:convert';
import 'dart:io' show HttpDate;

import 'package:http/http.dart' as http;

class SearchResult {
  final String title;
  final String url;
  final String snippet;
  final DateTime? published;
  const SearchResult({required this.title, required this.url, required this.snippet, this.published});
}

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

/// '13 Dec 2026', or '' when the search reported no date.
String formatPublished(DateTime? d) => d == null ? '' : '${d.day} ${_months[d.month - 1]} ${d.year}';

/// Tavily reports dates as 'Sun, 13 Dec 2026 06:23:01 GMT'.
DateTime? _parsePublished(Object? raw) {
  if (raw is! String || raw.isEmpty) return null;
  try {
    return HttpDate.parse(raw);
  } catch (_) {
    return DateTime.tryParse(raw);
  }
}

/// Sites whose dated posts crowd out real listings.
const _socialDomains = ['instagram.com', 'facebook.com', 'x.com', 'youtube.com', 'tiktok.com'];

class TavilyClient {
  static const _endpoint = 'https://api.tavily.com/search';

  /// One Tavily search. Best-effort: returns [] on any failure, never throws
  /// — mirrors the backend, since search results feed a ranking prompt that
  /// tolerates fewer hits, not a hard requirement.
  ///
  /// [timeRange] ('week', 'month' or 'year') keeps only pages published in that
  /// window, drops pages that carry no date at all, and skips social media.
  Future<List<SearchResult>> search(String apiKey, String query, {int maxResults = 8, String? timeRange}) async {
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
              if (timeRange != null) ...{
                'time_range': timeRange,
                'filter_by_published_date': true,
                'exclude_domains': _socialDomains,
              },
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
          published: _parsePublished(row['published_date']),
        ));
      }
      return results;
    } catch (_) {
      return [];
    }
  }

  /// Fans out several queries in parallel, de-duplicates by URL, preserves order.
  Future<List<SearchResult>> searchMany(String apiKey, List<String> queries,
      {int perQuery = 6, String? timeRange}) async {
    final batches =
        await Future.wait(queries.map((q) => search(apiKey, q, maxResults: perQuery, timeRange: timeRange)));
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
      final date = r.published == null ? '' : 'Published: ${formatPublished(r.published)}\n';
      lines.add('[${i + 1}] ${r.title}\n${r.url}\n$date${snippet.trimRight()}');
    }
    return lines.join('\n\n');
  }
}
