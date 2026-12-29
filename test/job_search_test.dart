import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:resume_radar/models.dart';
import 'package:resume_radar/services/resume_engine.dart';

final _profile = ResumeProfile(
  fullName: 'Sample Person',
  email: 'sample@example.com',
  phone: '',
  skills: ['Python', 'PyTorch', 'machine learning'],
  experience: [],
  education: [],
  projects: [],
);

Map<String, dynamic> _job(String url, {String posted = '3 years ago'}) => {
      'title': 'Engineer',
      'company': 'Acme',
      'location': 'Remote',
      'work_mode': 'remote',
      'match_score': 80,
      'match_reason': 'You fit.',
      'posted_date': posted,
      'url': url,
    };

class _Run {
  final searches = <Map<String, dynamic>>[];
  String prompt = '';
  Map<String, dynamic> ranking = {};
  List<Job> jobs = [];
}

/// Runs a real [ResumeEngine.matchJobs] with only the network faked.
Future<_Run> _match({
  List<String> locations = const ['Remote'],
  List<String> fields = const [],
  String? postedWithin,
  List<Map<String, dynamic>>? results,
  List<Map<String, dynamic>>? ranked,
}) async {
  final run = _Run();
  final client = MockClient((req) async {
    final body = jsonDecode(req.body) as Map<String, dynamic>;
    if (req.url.host == 'api.tavily.com') {
      run.searches.add(body);
      return http.Response(
          jsonEncode({
            'results': results ??
                [
                  {'title': 'A', 'url': 'https://x.test/a', 'content': 'a', 'published_date': 'Sun, 13 Dec 2026 06:23:01 GMT'}
                ]
          }),
          200);
    }
    run.ranking = body;
    run.prompt = body['messages'][1]['content'] as String;
    return http.Response(
        jsonEncode({
          'choices': [
            {
              'message': {'content': jsonEncode({'jobs': ranked ?? [_job('https://x.test/a')]})}
            }
          ]
        }),
        200);
  });
  await http.runWithClient(() async {
    final engine = ResumeEngine();
    run.jobs = postedWithin == null
        ? await engine.matchJobs('g', 't', _profile, locations, 'Both', fields: fields)
        : await engine.matchJobs('g', 't', _profile, locations, 'Both', fields: fields, postedWithin: postedWithin);
  }, () => client);
  return run;
}

String _queries(_Run run) => run.searches.map((s) => s['query']).join('\n');

void main() {
  test('every job search is limited to the past month and drops undated pages', () async {
    final run = await _match();
    expect(run.searches, isNotEmpty);
    for (final s in run.searches) {
      expect(s['time_range'], 'month');
      expect(s['filter_by_published_date'], true);
    }
  });

  test('social media posts are left out of job searches', () async {
    final run = await _match();
    for (final s in run.searches) {
      expect(s['exclude_domains'], containsAll(['instagram.com', 'facebook.com', 'x.com']));
    }
  });

  test('ranking keeps reasoning short so the job list fits in the token cap', () async {
    final run = await _match();
    expect(run.ranking['reasoning_effort'], 'low');
  });

  test('work mode spellings are accepted and normalised', () async {
    final run = await _match(results: [
      for (final id in ['a', 'b', 'c', 'd'])
        {'title': id, 'url': 'https://x.test/$id', 'content': id, 'published_date': 'Sun, 13 Dec 2026 06:23:01 GMT'}
    ], ranked: [
      for (final e in {'a': 'Onsite', 'b': '100% Remote', 'c': 'Hybrid', 'd': 'Full-time'}.entries)
        {..._job('https://x.test/${e.key}'), 'work_mode': e.value}
    ]);
    expect(run.jobs.map((j) => j.workMode), ['on-site', 'remote', 'hybrid', '']);
    // A strict list of values makes the provider reject the whole answer.
    final schema = run.ranking['response_format']['json_schema']['schema'];
    expect(schema['properties']['jobs']['items']['properties']['work_mode'].containsKey('enum'), false);
  });

  test('a chosen window is sent to the search', () async {
    final run = await _match(postedWithin: 'week');
    expect(run.searches.map((s) => s['time_range']).toSet(), {'week'});
  });

  test('posted date comes from the search result, not from the model', () async {
    final run = await _match();
    expect(run.jobs.single.postedDate, '13 Dec 2026');
  });

  test('a job whose link was not in the search results is dropped', () async {
    final run = await _match(ranked: [_job('https://x.test/invented'), _job('https://x.test/a')]);
    expect(run.jobs.map((j) => j.url), ['https://x.test/a']);
  });

  test('the model sees the newest listings first', () async {
    final run = await _match(results: [
      {'title': 'Old', 'url': 'https://x.test/a', 'content': 'a', 'published_date': 'Tue, 01 Dec 2026 05:00:00 GMT'},
      {'title': 'New', 'url': 'https://x.test/b', 'content': 'b', 'published_date': 'Mon, 21 Dec 2026 09:00:00 GMT'},
    ]);
    expect(run.prompt.indexOf('https://x.test/b'), lessThan(run.prompt.indexOf('https://x.test/a')));
    expect(run.prompt, contains('21 Dec 2026'));
  });

  test('a typed field is searched as written, not replaced by a guess from the resume', () async {
    final run = await _match(fields: ['Actuarial Science']);
    expect(_queries(run), contains('Actuarial Science'));
    expect(_queries(run), isNot(contains('machine learning')));
  });

  test('every chosen field is searched and ranked for', () async {
    final run = await _match(fields: ['backend', 'security', 'design', 'Actuarial Science']);
    for (final title in ['backend engineer', 'cybersecurity analyst', 'UX designer', 'Actuarial Science']) {
      expect(_queries(run), contains(title));
    }
    expect(run.searches.length, lessThanOrEqualTo(5));
    expect(run.prompt, contains('Backend / API, Cybersecurity, UI / UX Design, Actuarial Science'));
  });

  test('every chosen city is searched, within the five-query budget', () async {
    for (final fields in [<String>[], ['backend'], ['backend', 'security']]) {
      final run = await _match(locations: ['Remote', 'Pune', 'Berlin', 'Tokyo'], fields: fields);
      for (final city in ['Remote', 'Pune', 'Berlin', 'Tokyo']) {
        expect(_queries(run), contains(city), reason: '$fields');
      }
      expect(run.searches.length, lessThanOrEqualTo(5));
    }
  });
}
