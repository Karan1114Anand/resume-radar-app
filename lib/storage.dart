import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

/// A visitor's own Groq + Tavily keys. ResumeRadar has no backend of its
/// own — every request goes straight from this device to Groq/Tavily with
/// these, so both are required.
class ApiKeys {
  final String groq;
  final String tavily;
  const ApiKeys({required this.groq, required this.tavily});
}

/// Contact/preference details kept alongside the saved résumé, shown in the
/// Profile tab. Local-only, never sent anywhere except as part of ordinary
/// outreach-email requests (name/email/phone already exist in the parsed
/// résumé profile too — this is the user's own editable copy).
class PersonalInfo {
  final String name;
  final String email;
  final String phone;
  final String roleLookingFor;
  const PersonalInfo({this.name = '', this.email = '', this.phone = '', this.roleLookingFor = ''});

  bool get isEmpty => name.isEmpty && email.isEmpty && phone.isEmpty && roleLookingFor.isEmpty;
}

class Storage {
  static const _groqKey = 'resumeradar:groq_key';
  static const _tavilyKey = 'resumeradar:tavily_key';
  static const _onboardedKey = 'resumeradar:onboarded';
  static const _profileKey = 'resumeradar:saved_profile';
  static const _savedJobsKey = 'resumeradar:saved_jobs';

  static const _personalNameKey = 'resumeradar:personal_name';
  static const _personalEmailKey = 'resumeradar:personal_email';
  static const _personalPhoneKey = 'resumeradar:personal_phone';
  static const _personalRoleKey = 'resumeradar:personal_role';

  static const _passwordHashKey = 'resumeradar:password_hash';
  static const _passwordSaltKey = 'resumeradar:password_salt';

  // --- API keys (this device's own — required, no fallback) ------------

  static Future<ApiKeys?> readKeys() async {
    final prefs = await SharedPreferences.getInstance();
    final groq = prefs.getString(_groqKey)?.trim() ?? '';
    final tavily = prefs.getString(_tavilyKey)?.trim() ?? '';
    if (groq.isEmpty || tavily.isEmpty) return null;
    return ApiKeys(groq: groq, tavily: tavily);
  }

  static Future<void> writeKeys(String groq, String tavily) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_groqKey, groq.trim());
    await prefs.setString(_tavilyKey, tavily.trim());
  }

  static Future<void> clearKeys() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_groqKey);
    await prefs.remove(_tavilyKey);
  }

  static Future<bool> readOnboarded() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_onboardedKey) ?? false;
  }

  static Future<void> markOnboarded() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_onboardedKey, true);
  }

  // --- Local password (gates *viewing* the saved keys, not using them) -
  //
  // Set once at sign-up. We never store the password itself — only a salted
  // SHA-256 hash — so unlocking is a real comparison, not just an obscured
  // secret sitting in prefs. This does not protect the keys from someone
  // with a decompiler (nothing client-side can); it stops a casual glance
  // at Account by someone else with the phone unlocked.

  static String _hashPassword(String password, String salt) {
    return sha256.convert(utf8.encode('$salt:$password')).toString();
  }

  static Future<void> setPassword(String password) async {
    final prefs = await SharedPreferences.getInstance();
    final salt = List.generate(16, (_) => Random.secure().nextInt(256)).map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    await prefs.setString(_passwordSaltKey, salt);
    await prefs.setString(_passwordHashKey, _hashPassword(password, salt));
  }

  static Future<bool> hasPassword() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_passwordHashKey) != null;
  }

  static Future<bool> verifyPassword(String password) async {
    final prefs = await SharedPreferences.getInstance();
    final salt = prefs.getString(_passwordSaltKey);
    final hash = prefs.getString(_passwordHashKey);
    if (salt == null || hash == null) return false;
    return _hashPassword(password, salt) == hash;
  }

  // --- Personal info (Profile tab) --------------------------------------

  static Future<PersonalInfo> readPersonalInfo() async {
    final prefs = await SharedPreferences.getInstance();
    return PersonalInfo(
      name: prefs.getString(_personalNameKey) ?? '',
      email: prefs.getString(_personalEmailKey) ?? '',
      phone: prefs.getString(_personalPhoneKey) ?? '',
      roleLookingFor: prefs.getString(_personalRoleKey) ?? '',
    );
  }

  static Future<void> writePersonalInfo(PersonalInfo info) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_personalNameKey, info.name.trim());
    await prefs.setString(_personalEmailKey, info.email.trim());
    await prefs.setString(_personalPhoneKey, info.phone.trim());
    await prefs.setString(_personalRoleKey, info.roleLookingFor.trim());
  }

  // --- Saved résumé profile (local-only, reusable across sessions) -----

  static Future<ResumeProfile?> readSavedProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_profileKey);
    if (raw == null) return null;
    try {
      return ResumeProfile.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  static Future<void> writeSavedProfile(ResumeProfile profile) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_profileKey, jsonEncode(profile.toJson()));
  }

  static Future<void> clearSavedProfile() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_profileKey);
  }

  // --- Saved job openings (Saved Jobs tab) ------------------------------

  static Future<List<Job>> readSavedJobs() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_savedJobsKey);
    if (raw == null) return [];
    try {
      final list = jsonDecode(raw) as List;
      return list.map((j) => Job.fromJson(j as Map<String, dynamic>)).toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> _writeSavedJobs(List<Job> jobs) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_savedJobsKey, jsonEncode(jobs.map((j) => j.toJson()).toList()));
  }

  /// Adds a job (or replaces it, if already saved under the same key) at the
  /// front of the saved list.
  static Future<void> saveJob(Job job) async {
    final jobs = await readSavedJobs();
    jobs.removeWhere((j) => j.key == job.key);
    jobs.insert(0, job);
    await _writeSavedJobs(jobs);
  }

  static Future<void> removeSavedJob(String jobKey) async {
    final jobs = await readSavedJobs();
    jobs.removeWhere((j) => j.key == jobKey);
    await _writeSavedJobs(jobs);
  }

  static Future<bool> isJobSaved(String jobKey) async {
    final jobs = await readSavedJobs();
    return jobs.any((j) => j.key == jobKey);
  }
}
