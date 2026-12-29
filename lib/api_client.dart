import 'dart:typed_data';

import 'models.dart';
import 'services/resume_engine.dart';
import 'storage.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  ApiException(this.message, {this.statusCode});
  @override
  String toString() => message;
}

/// What the screens call. Each method loads the saved keys and hands off to
/// [ResumeEngine], which talks to Groq and Tavily directly.
class ApiClient {
  final _engine = ResumeEngine();

  Future<ApiKeys> _requireKeys() async {
    final keys = await Storage.readKeys();
    if (keys == null) {
      throw ApiException('Add your Groq and Tavily API keys in Account to use ResumeRadar.');
    }
    return keys;
  }

  Future<ResumeProfile> parseResume(Uint8List bytes, String filename) async {
    final keys = await _requireKeys();
    try {
      return await _engine.parseResume(keys.groq, bytes);
    } on EngineException catch (e) {
      throw ApiException(e.message, statusCode: e.statusCode);
    }
  }

  Future<List<Job>> matchJobs(
    ResumeProfile profile,
    List<String> locations,
    String jobType, {
    List<String> fields = const [],
    String postedWithin = 'month',
  }) async {
    final keys = await _requireKeys();
    try {
      return await _engine.matchJobs(keys.groq, keys.tavily, profile, locations, jobType,
          fields: fields, postedWithin: postedWithin);
    } on EngineException catch (e) {
      throw ApiException(e.message, statusCode: e.statusCode);
    }
  }

  Future<OutreachDraft> draftOutreach(ResumeProfile profile, Job job) async {
    final keys = await _requireKeys();
    try {
      return await _engine.draftOutreach(keys.groq, keys.tavily, profile, job);
    } on EngineException catch (e) {
      throw ApiException(e.message, statusCode: e.statusCode);
    }
  }

  Future<GeneratedEmail> generateEmail(ResumeProfile profile, Job job, Contact contact) async {
    final keys = await _requireKeys();
    try {
      return await _engine.generateEmail(keys.groq, profile, job, contact);
    } on EngineException catch (e) {
      throw ApiException(e.message, statusCode: e.statusCode);
    }
  }
}
