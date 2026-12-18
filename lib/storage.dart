import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

/// The user's own Groq and Tavily keys. Requests go straight from the device
/// to both services, so both are required.
class ApiKeys {
  final String groq;
  final String tavily;
  const ApiKeys({required this.groq, required this.tavily});
}

/// Contact details kept next to the saved résumé and shown in the Profile
/// tab. They stay on the device and only leave it inside outreach requests.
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

  static const _secure = FlutterSecureStorage();

  // API keys live in the Android keystore-backed secure storage. Older builds
  // kept them in SharedPreferences, so move them over on first read.

  static Future<ApiKeys?> readKeys() async {
    await _migrateLegacyKeys();
    final groq = (await _secure.read(key: _groqKey))?.trim() ?? '';
    final tavily = (await _secure.read(key: _tavilyKey))?.trim() ?? '';
    if (groq.isEmpty || tavily.isEmpty) return null;
    return ApiKeys(groq: groq, tavily: tavily);
  }

  static Future<void> writeKeys(String groq, String tavily) async {
    await _secure.write(key: _groqKey, value: groq.trim());
    await _secure.write(key: _tavilyKey, value: tavily.trim());
  }

  static Future<void> clearKeys() async {
    await _secure.delete(key: _groqKey);
    await _secure.delete(key: _tavilyKey);
  }

  static Future<void> _migrateLegacyKeys() async {
    final prefs = await SharedPreferences.getInstance();
    final groq = prefs.getString(_groqKey);
    final tavily = prefs.getString(_tavilyKey);
    if (groq == null && tavily == null) return;
    if (groq != null) await _secure.write(key: _groqKey, value: groq);
    if (tavily != null) await _secure.write(key: _tavilyKey, value: tavily);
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

  // Local password. It only gates viewing the saved keys in Account. Only a
  // salted PBKDF2-HMAC-SHA256 hash is stored. Hashes written by older builds
  // (a single salted SHA-256) still verify and are upgraded on the next
  // successful unlock.

  static const _pbkdf2Rounds = 100000;
  static const _passwordKdfKey = 'resumeradar:password_kdf';

  static List<int> _pbkdf2(String password, String salt, int rounds) {
    final hmac = Hmac(sha256, utf8.encode(password));
    final saltBytes = utf8.encode(salt);
    var u = hmac.convert([...saltBytes, 0, 0, 0, 1]).bytes;
    final out = List<int>.from(u);
    for (var i = 1; i < rounds; i++) {
      u = hmac.convert(u).bytes;
      for (var j = 0; j < out.length; j++) {
        out[j] ^= u[j];
      }
    }
    return out;
  }

  static String _legacyHash(String password, String salt) {
    return sha256.convert(utf8.encode('$salt:$password')).toString();
  }

  static String _hash(String password, String salt) {
    return _pbkdf2(password, salt, _pbkdf2Rounds).map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  static Future<void> setPassword(String password) async {
    final prefs = await SharedPreferences.getInstance();
    final rng = Random.secure();
    final salt = List.generate(16, (_) => rng.nextInt(256)).map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    await prefs.setString(_passwordSaltKey, salt);
    await prefs.setString(_passwordHashKey, _hash(password, salt));
    await prefs.setString(_passwordKdfKey, 'pbkdf2');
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
    if (prefs.getString(_passwordKdfKey) == 'pbkdf2') {
      return _hash(password, salt) == hash;
    }
    if (_legacyHash(password, salt) != hash) return false;
    await setPassword(password);
    return true;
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
