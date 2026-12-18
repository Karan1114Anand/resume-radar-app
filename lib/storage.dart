import 'dart:convert';
import 'dart:isolate';
import 'dart:math';

import 'package:crypto/crypto.dart' show sha256;
import 'package:cryptography/cryptography.dart';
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

  // API keys are stored encrypted with AES-256-GCM under a key derived from
  // the user's password (PBKDF2-HMAC-SHA256 with its own random salt, separate
  // from the salt behind the stored password verifier). Without the password
  // the stored value is unreadable. Decrypted keys and the derived key only
  // live in memory for the current session, so the user unlocks once per
  // launch. Keys written by older builds (plaintext in secure storage or
  // SharedPreferences) are encrypted on the next successful unlock.

  static const _encKeysKey = 'resumeradar:keys_enc';
  static const _encSaltKey = 'resumeradar:enc_salt';
  static const _encRounds = 150000;
  static final _aes = AesGcm.with256bits();

  static ApiKeys? _sessionKeys;
  static SecretKey? _sessionKey;

  /// Forgets the in-memory keys, so the next use needs the password again.
  static void lock() {
    _sessionKeys = null;
    _sessionKey = null;
  }

  static Future<SecretKey> _deriveKey(String password, List<int> salt) async {
    return SecretKey(await _kdf(password, salt, _encRounds));
  }

  // PBKDF2 is slow on purpose, so run it off the UI isolate.
  static Future<List<int>> _kdf(String password, List<int> salt, int rounds) {
    return Isolate.run(() async {
      final key = await Pbkdf2(macAlgorithm: Hmac.sha256(), iterations: rounds, bits: 256)
          .deriveKeyFromPassword(password: password, nonce: salt);
      return key.extractBytes();
    });
  }

  static Future<ApiKeys?> _readLegacyPlain() async {
    final prefs = await SharedPreferences.getInstance();
    final groq = ((await _secure.read(key: _groqKey)) ?? prefs.getString(_groqKey) ?? '').trim();
    final tavily = ((await _secure.read(key: _tavilyKey)) ?? prefs.getString(_tavilyKey) ?? '').trim();
    if (groq.isEmpty || tavily.isEmpty) return null;
    return ApiKeys(groq: groq, tavily: tavily);
  }

  static Future<void> _deleteLegacyPlain() async {
    final prefs = await SharedPreferences.getInstance();
    await _secure.delete(key: _groqKey);
    await _secure.delete(key: _tavilyKey);
    await prefs.remove(_groqKey);
    await prefs.remove(_tavilyKey);
  }

  static Future<void> _storeEncrypted(ApiKeys keys, SecretKey key) async {
    final plain = utf8.encode(jsonEncode({'g': keys.groq, 't': keys.tavily}));
    final box = await _aes.encrypt(plain, secretKey: key);
    await _secure.write(key: _encKeysKey, value: base64Encode(box.concatenation()));
  }

  static Future<ApiKeys?> _loadEncrypted(SecretKey key) async {
    final raw = await _secure.read(key: _encKeysKey);
    if (raw == null) return null;
    final box = SecretBox.fromConcatenation(base64Decode(raw), nonceLength: 12, macLength: 16);
    final plain = await _aes.decrypt(box, secretKey: key);
    final m = jsonDecode(utf8.decode(plain)) as Map<String, dynamic>;
    return ApiKeys(groq: m['g'] as String, tavily: m['t'] as String);
  }

  /// True when the app has a password and the keys haven't been unlocked yet
  /// in this session, so the unlock screen must run before anything uses them.
  static Future<bool> needsUnlock() async {
    if (_sessionKeys != null) return false;
    if (!await hasPassword()) return false;
    return await _secure.read(key: _encKeysKey) != null || await _readLegacyPlain() != null;
  }

  /// Checks the password and, if right, decrypts the keys into memory. Also
  /// encrypts any plaintext keys left by an older build.
  static Future<bool> unlock(String password) async {
    if (!await verifyPassword(password)) return false;
    final saltB64 = await _secure.read(key: _encSaltKey);
    if (saltB64 == null) {
      // Installs from before encryption: create the encryption salt now.
      await _setUpEncryption(password);
      return true;
    }
    final key = await _deriveKey(password, base64Decode(saltB64));
    try {
      final keys = await _loadEncrypted(key);
      _sessionKey = key;
      _sessionKeys = keys;
      final legacy = await _readLegacyPlain();
      if (legacy != null) {
        _sessionKeys = legacy;
        await _storeEncrypted(legacy, key);
        await _deleteLegacyPlain();
      }
      return true;
    } on SecretBoxAuthenticationError {
      return false;
    }
  }

  /// Fresh encryption salt and key for [password], re-encrypting whatever keys
  /// are in memory (or still stored in plaintext from an older build).
  static Future<void> _setUpEncryption(String password) async {
    final keys = _sessionKeys ?? await _readLegacyPlain();
    final salt = _randomBytes(16);
    final key = await _deriveKey(password, salt);
    await _secure.write(key: _encSaltKey, value: base64Encode(salt));
    _sessionKey = key;
    _sessionKeys = keys;
    if (keys != null) await _storeEncrypted(keys, key);
    await _deleteLegacyPlain();
  }

  static List<int> _randomBytes(int n) {
    final rng = Random.secure();
    return List.generate(n, (_) => rng.nextInt(256));
  }

  /// The keys for this session, or null while locked or before they're set.
  static Future<ApiKeys?> readKeys() async {
    if (_sessionKeys != null) return _sessionKeys;
    // No password yet (very old install): the keys are still plaintext.
    if (!await hasPassword()) return _readLegacyPlain();
    return null;
  }

  /// Saves the keys encrypted. Needs the password set and unlocked first.
  static Future<void> writeKeys(String groq, String tavily) async {
    final keys = ApiKeys(groq: groq.trim(), tavily: tavily.trim());
    final key = _sessionKey;
    if (key == null) {
      // No password exists yet to encrypt under; keep them until it is set.
      await _secure.write(key: _groqKey, value: keys.groq);
      await _secure.write(key: _tavilyKey, value: keys.tavily);
      return;
    }
    await _storeEncrypted(keys, key);
    _sessionKeys = keys;
  }

  static Future<void> clearKeys() async {
    await _secure.delete(key: _encKeysKey);
    await _deleteLegacyPlain();
    _sessionKeys = null;
  }

  static Future<bool> readOnboarded() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_onboardedKey) ?? false;
  }

  static Future<void> markOnboarded() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_onboardedKey, true);
  }

  // Local password. It unlocks the encrypted keys. Only a salted
  // PBKDF2-HMAC-SHA256 verifier hash is stored, with a salt separate from the
  // one used to derive the encryption key. Hashes written by older builds
  // (a single salted SHA-256) still verify and are upgraded on the next
  // successful unlock.

  static const _pbkdf2Rounds = 100000;
  static const _passwordKdfKey = 'resumeradar:password_kdf';

  static Future<List<int>> _pbkdf2(String password, String salt, int rounds) {
    return _kdf(password, utf8.encode(salt), rounds);
  }

  static String _legacyHash(String password, String salt) {
    return sha256.convert(utf8.encode('$salt:$password')).toString();
  }

  static Future<String> _hash(String password, String salt) async {
    return (await _pbkdf2(password, salt, _pbkdf2Rounds)).map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  /// Sets (or changes) the password. This also makes a new encryption salt
  /// and re-encrypts the keys, so call it while the keys are unlocked.
  static Future<void> setPassword(String password) async {
    final prefs = await SharedPreferences.getInstance();
    final salt = _randomBytes(16).map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    await prefs.setString(_passwordSaltKey, salt);
    await prefs.setString(_passwordHashKey, await _hash(password, salt));
    await prefs.setString(_passwordKdfKey, 'pbkdf2');
    await _setUpEncryption(password);
  }

  static Future<bool> hasPassword() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_passwordHashKey) != null;
  }

  static Future<void> _upgradeLegacyHash(String password) async {
    final prefs = await SharedPreferences.getInstance();
    final salt = _randomBytes(16).map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    await prefs.setString(_passwordSaltKey, salt);
    await prefs.setString(_passwordHashKey, await _hash(password, salt));
    await prefs.setString(_passwordKdfKey, 'pbkdf2');
  }

  static Future<bool> verifyPassword(String password) async {
    final prefs = await SharedPreferences.getInstance();
    final salt = prefs.getString(_passwordSaltKey);
    final hash = prefs.getString(_passwordHashKey);
    if (salt == null || hash == null) return false;
    if (prefs.getString(_passwordKdfKey) == 'pbkdf2') {
      return await _hash(password, salt) == hash;
    }
    if (_legacyHash(password, salt) != hash) return false;
    await _upgradeLegacyHash(password);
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
