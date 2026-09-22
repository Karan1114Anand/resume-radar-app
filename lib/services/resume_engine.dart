import 'dart:typed_data';

import '../models.dart';
import 'groq_client.dart';
import 'job_profiles_data.dart';
import 'pdf_extractor.dart';
import 'tavily_client.dart';

class EngineException implements Exception {
  final String message;
  final int? statusCode; // 404 mirrors "no results found", matching the old backend contract
  EngineException(this.message, {this.statusCode});
  @override
  String toString() => message;
}

/// On-device replacement for the FastAPI backend. Every route in
/// `backend/routes/*.py` + `backend/services/llm.py` + `backend/services/search.py`
/// is ported here 1:1, called directly against Groq + Tavily with the user's own
/// keys — no server, no network dependency beyond those two providers.
class ResumeEngine {
  final _groq = GroqClient();
  final _tavily = TavilyClient();
  final _pdf = PdfExtractor();

  // ------------------------------------------------------------------ //
  // Route: /parse-resume
  // ------------------------------------------------------------------ //

  static const _profileSchema = {
    'type': 'object',
    'properties': {
      'full_name': {'type': 'string'},
      'email': {'type': 'string'},
      'phone': {'type': 'string'},
      'skills': {
        'type': 'array',
        'items': {'type': 'string'}
      },
      'experience': {
        'type': 'array',
        'items': {
          'type': 'object',
          'properties': {
            'company': {'type': 'string'},
            'role': {'type': 'string'},
            'duration': {'type': 'string'},
            'description': {'type': 'string'},
          },
          'required': ['company', 'role', 'duration', 'description'],
          'additionalProperties': false,
        },
      },
      'education': {
        'type': 'array',
        'items': {
          'type': 'object',
          'properties': {
            'institution': {'type': 'string'},
            'degree': {'type': 'string'},
            'year': {'type': 'string'},
          },
          'required': ['institution', 'degree', 'year'],
          'additionalProperties': false,
        },
      },
      'projects': {
        'type': 'array',
        'items': {'type': 'string'}
      },
    },
    'required': ['full_name', 'email', 'phone', 'skills', 'experience', 'education', 'projects'],
    'additionalProperties': false,
  };

  static const _parseSystem = 'Extract from this resume: full_name, email, phone, skills (array), '
      'experience (array of {company, role, duration, description}), education '
      '(array of {institution, degree, year}), projects (array). Return only '
      'valid JSON, no markdown. Use an empty string or empty array when a field '
      'is not present.';

  Future<ResumeProfile> parseResume(String groqKey, Uint8List bytes) async {
    final String text;
    try {
      text = _pdf.extractText(bytes);
    } on PdfValidationException catch (e) {
      throw EngineException(e.message);
    }
    try {
      final data = await _groq.structured(
        apiKey: groqKey,
        system: _parseSystem,
        user: text,
        name: 'resume_profile',
        schema: _profileSchema,
        maxTokens: 4000,
      );
      return ResumeProfile.fromJson(data);
    } on GroqException catch (e) {
      throw EngineException(e.message);
    } catch (_) {
      throw EngineException('Resume analysis failed. Please try again.');
    }
  }

  // ------------------------------------------------------------------ //
  // Route: /match-jobs
  // ------------------------------------------------------------------ //

  static const _jobsSchema = {
    'type': 'object',
    'properties': {
      'jobs': {
        'type': 'array',
        'items': {
          'type': 'object',
          'properties': {
            'title': {'type': 'string'},
            'company': {'type': 'string'},
            'location': {'type': 'string'},
            'work_mode': {
              'type': 'string',
              'enum': ['remote', 'hybrid', 'on-site', '']
            },
            'match_score': {'type': 'integer'},
            'match_reason': {'type': 'string'},
            'posted_date': {'type': 'string'},
            'url': {'type': 'string'},
          },
          'required': ['title', 'company', 'location', 'work_mode', 'match_score', 'match_reason', 'posted_date', 'url'],
          'additionalProperties': false,
        },
      },
    },
    'required': ['jobs'],
    'additionalProperties': false,
  };

  List<String> _jobQueries(ResumeProfile profile, List<String> locations, String jobType, JobProfileDef? chosen) {
    final topSkills = profile.skills.take(5).join(', ');
    final typeHint = {
          'Internship': 'internship',
          'Full-time': 'full time job',
          'Both': 'job OR internship',
        }[jobType] ??
        'job';
    final locs = locations.isNotEmpty ? locations : ['Remote'];

    final queries = <String>[];
    if (chosen != null) {
      for (final title in chosen.titles.take(2)) {
        for (final loc in locs.take(2)) {
          queries.add('$title $typeHint $loc hiring apply');
        }
      }
      queries.add('${chosen.titles.first} $typeHint ${locs.first} '
          '(site:boards.greenhouse.io OR site:jobs.lever.co OR site:linkedin.com/jobs/view OR site:wellfound.com)');
    } else {
      final role = profile.experience.map((e) => e.role).firstWhere((r) => r.isNotEmpty, orElse: () => topSkills.isNotEmpty ? topSkills : 'software');
      final primarySkill = topSkills.isNotEmpty ? topSkills.split(', ').first : role;
      for (final loc in locs.take(3)) {
        queries.add('$role $typeHint $loc hiring apply');
      }
      queries.add('$primarySkill $typeHint ${locs.first} '
          '(site:boards.greenhouse.io OR site:jobs.lever.co OR site:linkedin.com/jobs/view OR site:wellfound.com)');
    }
    return queries.take(5).toList();
  }

  Future<List<Job>> matchJobs(
    String groqKey,
    String tavilyKey,
    ResumeProfile profile,
    List<String> locations,
    String jobType, {
    String jobProfile = 'Auto',
  }) async {
    final chosen = getJobProfile(jobProfile) ??
        inferJobProfile(profile.skills, profile.experience.map((e) => e.role).where((r) => r.isNotEmpty).toList());

    final results = await _tavily.searchMany(tavilyKey, _jobQueries(profile, locations, jobType, chosen), perQuery: 8);
    if (results.isEmpty) {
      throw EngineException('No job listings turned up for that search. Try broadening your locations or job type.', statusCode: 404);
    }

    final focus = chosen != null
        ? '\nThe candidate is specifically looking for ${chosen.label} roles. Rank '
            'listings in that discipline highest, and drop listings from unrelated '
            'disciplines even if the candidate\'s general skills would fit them.\n'
        : '';
    final system = 'You are a job-matching engine. You are given real web-search results for '
        'job listings plus a candidate profile. Select and rank the best matches.\n'
        '$focus'
        'Rules: use ONLY listings present in the search results — never invent a '
        'company, title, or URL. Copy each url verbatim from the results. Score '
        '0-100 by skill / seniority / location overlap. match_reason is 2-3 '
        'sentences written in the SECOND PERSON, addressed to the candidate as '
        '\'you\' / \'your\' (e.g. \'Your FastAPI and Redis work maps directly to this '
        'backend role.\'). Never refer to the candidate in the third person or by '
        'name, and do not overstate their experience. If a field is unknown, use '
        'an empty string; use 0 only if you genuinely cannot estimate a score. '
        'Return up to 10 jobs, best first. If nothing in the results is a real job '
        'listing, return an empty jobs array.';
    final user = 'Candidate profile (JSON):\n${_jsonPretty(profile.toJson())}\n\n'
        'Preferred locations: ${locations.isEmpty ? 'Any' : locations.join(', ')}\n'
        'Job type: $jobType\n'
        '${chosen != null ? 'Target discipline: ${chosen.label}\n' : ''}'
        '\nSearch results:\n${_tavily.asContext(results)}';

    Map<String, dynamic> data;
    try {
      data = await _groq.structured(
        apiKey: groqKey,
        system: system,
        user: user,
        name: 'job_matches',
        schema: _jobsSchema,
        maxTokens: 3500,
      );
    } on GroqException catch (e) {
      throw EngineException(e.message);
    } catch (_) {
      throw EngineException('Job matching failed. Please try again.');
    }

    final rawJobs = (data['jobs'] as List? ?? []);
    final jobs = <Job>[];
    for (final item in rawJobs) {
      try {
        jobs.add(Job.fromJson(item as Map<String, dynamic>));
      } catch (_) {
        continue;
      }
    }
    if (jobs.isEmpty) {
      throw EngineException('No matching jobs found. Try broadening your locations or job type.', statusCode: 404);
    }
    return jobs.take(10).toList();
  }

  // ------------------------------------------------------------------ //
  // Contact + outreach email (shared schema/rules)
  // ------------------------------------------------------------------ //

  static const _contactSchema = {
    'type': 'object',
    'properties': {
      'found': {'type': 'boolean'},
      'name': {'type': 'string'},
      'title': {'type': 'string'},
      'linkedin_url': {'type': 'string'},
      'email': {'type': 'string'},
      'confidence': {
        'type': 'string',
        'enum': ['Verified', 'Likely', 'Estimated', '']
      },
    },
    'required': ['found', 'name', 'title', 'linkedin_url', 'email', 'confidence'],
    'additionalProperties': false,
  };

  static const _emailSchema = {
    'type': 'object',
    'properties': {
      'subject': {'type': 'string'},
      'body': {'type': 'string'},
    },
    'required': ['subject', 'body'],
    'additionalProperties': false,
  };

  static const _emailRules = 'Write the email ENTIRELY IN THE FIRST PERSON, as the job seeker speaking '
      '(\'I\', \'my\', \'me\'). Never describe the job seeker in the third person. Only '
      'state facts present in the profile — never inflate years of experience, '
      'titles, or numbers.\n'
      'DO NOT write the job seeker\'s name anywhere — not in the subject, not in '
      'the intro, not in a sign-off. DO NOT write any closing line or signature '
      'block (no \'Best,\', no \'Regards,\', no name, no contact details). End the '
      'body immediately after the call to action — a signature is added afterward.\n'
      'Include: a tailored subject line (no personal names in it); a one-line '
      'intro; 1-2 specific skills of mine tied to this role; a short, low-pressure '
      'call to action. Under 160 words. Warm and direct, not generic or fawning.';

  List<String> _contactQueries(String company, String jobTitle) => [
        '"$company" recruiter OR "talent acquisition" linkedin',
        '"$company" hiring manager OR "people team" $jobTitle',
      ];

  /// One Groq call: extract a hiring contact from search results + write the
  /// outreach email. Mirrors `/draft-outreach` — one model call per role acted on.
  Future<OutreachDraft> draftOutreach(String groqKey, String tavilyKey, ResumeProfile profile, Job job) async {
    final results = await _tavily.searchMany(tavilyKey, _contactQueries(job.company, job.title), perQuery: 8);

    final system = 'You help a job seeker reach out about a role. Do TWO things, return both.\n'
        '1) contact: from the web-search results, extract ONE real hiring contact '
        'at the company (recruiter / talent-acquisition preferred, then hiring '
        'manager / team lead). NEVER invent a name, email, or LinkedIn URL — every '
        'value must be traceable to the results; copy linkedin_url verbatim. If no '
        'real, specific person is present, set {"found": false} with empty strings. '
        'confidence: Verified if a source explicitly ties them to hiring here, '
        'Likely if strongly implied, Estimated if a guess.\n'
        '2) email: a cold outreach email FROM THE JOB SEEKER. $_emailRules '
        'If a contact was found, greet them by first name; otherwise \'Hi there,\'.';
    final user = 'Job seeker profile (JSON):\n${_jsonPretty(profile.toJson())}\n\n'
        'Target role (JSON):\n${_jsonPretty(job.toJson())}\n\n'
        'Web-search results for a contact:\n${_tavily.asContext(results)}';

    Map<String, dynamic> data;
    try {
      data = await _groq.structured(
        apiKey: groqKey,
        system: system,
        user: user,
        name: 'outreach_draft',
        schema: {
          'type': 'object',
          'properties': {'contact': _contactSchema, 'email': _emailSchema},
          'required': ['contact', 'email'],
          'additionalProperties': false,
        },
        maxTokens: 2600,
      );
    } on GroqException catch (e) {
      throw EngineException(e.message);
    } catch (_) {
      throw EngineException('Could not draft your outreach. Please try again.');
    }

    var contact = Contact.fromJson((data['contact'] as Map<String, dynamic>?) ?? {});
    if (!contact.found || (contact.name ?? '').isEmpty) {
      contact = Contact(found: false, name: '', title: '', linkedinUrl: '', email: '', confidence: '');
    }
    final email = _finalizeEmail((data['email'] as Map<String, dynamic>?) ?? {}, profile, job);
    return OutreachDraft(contact: contact, email: email);
  }

  /// Email-only redraft, reusing an already-known contact.
  Future<GeneratedEmail> generateEmail(String groqKey, ResumeProfile profile, Job job, Contact contact) async {
    final greeting = (contact.found && (contact.name ?? '').isNotEmpty)
        ? 'A hiring contact was found: ${contact.name}. Greet them by first name.'
        : 'No named contact — open the body with \'Hi there,\'.';
    final user = 'Write a cold outreach email FROM THE JOB SEEKER about this role.\n\n'
        'Job seeker profile:\n${_jsonPretty(profile.toJson())}\n\n'
        'Target role:\n${_jsonPretty(job.toJson())}\n\n'
        '$greeting\n\n$_emailRules';

    Map<String, dynamic> data;
    try {
      data = await _groq.structured(
        apiKey: groqKey,
        system: 'You write concise first-person cold outreach emails for job seekers.',
        user: user,
        name: 'outreach_email',
        schema: _emailSchema,
        maxTokens: 1400,
      );
    } on GroqException catch (e) {
      throw EngineException(e.message);
    } catch (_) {
      throw EngineException('Email generation failed. Please try again.');
    }
    return _finalizeEmail(data, profile, job);
  }

  // ------------------------------------------------------------------ //
  // Email post-processing — port of llm.py's signature/subject scrubbing.
  // The model never writes the seeker's name (small models mangle unusual
  // names); we always strip whatever it wrote and re-append it ourselves.
  // ------------------------------------------------------------------ //

  static final _closingRe = RegExp(
    r'\n+\s*(?:best(?:\s+regards)?|kind\s+regards|warm\s+regards|regards|sincerely|'
    r'thanks(?:\s+again)?|thank\s+you|cheers|yours(?:\s+sincerely|\s+truly)?)'
    r'\s*[,.]?\s*\n.*$',
    caseSensitive: false,
    dotAll: true,
  );

  String _stripModelSignoff(String rawBody, ResumeProfile profile) {
    var body = _closingRe.hasMatch(rawBody.trimRight()) ? rawBody.trimRight().replaceAll(_closingRe, '') : rawBody.trimRight();
    body = body.trimRight();

    final email = profile.email.trim().toLowerCase();
    final phoneDigits = profile.phone.replaceAll(RegExp(r'\D'), '');
    final name = profile.fullName.trim();
    final nameParts = name.split(RegExp(r'\s+')).where((p) => p.length > 1).map((p) => p.toLowerCase()).toSet();

    final lines = body.split('\n');
    while (lines.isNotEmpty) {
      final tail = lines.last.trim();
      final low = tail.toLowerCase();
      final tailDigits = tail.replaceAll(RegExp(r'\D'), '');
      final tailWords = RegExp(r'[a-z]+').allMatches(low).map((m) => m.group(0)!).toSet();

      final isSignoffDebris = tail.isEmpty ||
          (email.isNotEmpty && low.contains(email)) ||
          (phoneDigits.length >= 7 && tailDigits.contains(phoneDigits)) ||
          (nameParts.isNotEmpty &&
              tail.split(RegExp(r'\s+')).length <= 4 &&
              !RegExp(r'[.?!:]$').hasMatch(tail) &&
              (low == name.toLowerCase() || nameParts.intersection(tailWords).isNotEmpty));

      if (isSignoffDebris) {
        lines.removeLast();
      } else {
        break;
      }
    }
    return lines.join('\n').trimRight();
  }

  String _appendSignature(String body, ResumeProfile profile) {
    final parts = [profile.fullName.trim(), profile.email.trim(), profile.phone.trim()].where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return body.trimRight();
    return '${body.trimRight()}\n\nBest regards,\n${parts.join('\n')}';
  }

  String _cleanSubject(String subject, ResumeProfile profile, Job? job) {
    final name = profile.fullName.trim();
    var s = subject.trim();
    if (name.isNotEmpty) {
      s = s.replaceAll(RegExp(RegExp.escape(name), caseSensitive: false), '');
      for (final part in name.split(RegExp(r'\s+'))) {
        if (part.length > 2) {
          s = s.replaceAll(RegExp(r'\b' + RegExp.escape(part) + r'\b', caseSensitive: false), '');
        }
      }
    }
    // drop a dangling "... from/by <Capitalised Name>" the model may have appended
    s = s.replaceAll(RegExp(r'\s*(?:from|by|[-–—|])\s+[A-Z][a-z.]+(?:\s+[A-Z][a-z.]+){0,2}\s*$'), '');
    s = s.trim();
    s = s.replaceAll(RegExp(r'\s*[–—\-|:]\s*$'), '');
    s = s.replaceAll(RegExp(r'^\s*[–—\-|:]\s*'), '');
    s = s.replaceAll(RegExp(r'\s{2,}'), ' ').trim();

    if (s.length < 6 || !s.contains(' ')) {
      final title = (job?.title ?? '').trim().isNotEmpty ? job!.title.trim() : 'your team';
      final company = (job?.company ?? '').trim();
      return 'Interested in the $title role${company.isNotEmpty ? ' at $company' : ''}';
    }
    return s;
  }

  GeneratedEmail _finalizeEmail(Map<String, dynamic> email, ResumeProfile profile, Job? job) {
    final body = _stripModelSignoff((email['body'] as String?) ?? '', profile);
    return GeneratedEmail(
      subject: _cleanSubject((email['subject'] as String?) ?? '', profile, job),
      body: _appendSignature(body, profile),
    );
  }

  String _jsonPretty(Map<String, dynamic> json) {
    const encoder = _CompactJsonEncoder();
    return encoder.convert(json);
  }
}

/// Minimal stand-in for Python's `json.dumps(x, indent=2)` — the exact
/// formatting doesn't matter to the model, just that it's readable JSON.
class _CompactJsonEncoder {
  const _CompactJsonEncoder();
  String convert(Object? value) => _encode(value, 0);

  String _encode(Object? value, int indent) {
    final pad = '  ' * (indent + 1);
    final closePad = '  ' * indent;
    if (value is Map) {
      if (value.isEmpty) return '{}';
      final entries = value.entries.map((e) => '$pad"${e.key}": ${_encode(e.value, indent + 1)}').join(',\n');
      return '{\n$entries\n$closePad}';
    }
    if (value is List) {
      if (value.isEmpty) return '[]';
      final items = value.map((v) => '$pad${_encode(v, indent + 1)}').join(',\n');
      return '[\n$items\n$closePad]';
    }
    if (value is String) return _jsonString(value);
    if (value is bool || value is num || value == null) return '$value';
    return _jsonString(value.toString());
  }

  String _jsonString(String s) {
    final escaped = s
        .replaceAll('\\', '\\\\')
        .replaceAll('"', '\\"')
        .replaceAll('\n', '\\n')
        .replaceAll('\r', '\\r')
        .replaceAll('\t', '\\t');
    return '"$escaped"';
  }
}
