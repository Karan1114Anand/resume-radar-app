import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:resume_radar/storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Map<String, String> secure;

  setUp(() {
    secure = {};
    FlutterSecureStorage.setMockInitialValues(secure);
    SharedPreferences.setMockInitialValues({});
    Storage.lock();
  });

  test('keys are stored encrypted and need the password to come back', () async {
    await Storage.setPassword('hunter2');
    await Storage.writeKeys('gsk_secret_groq', 'tvly_secret_tavily');

    final stored = secure.values.join('|');
    expect(stored.contains('gsk_secret_groq'), isFalse);
    expect(stored.contains('tvly_secret_tavily'), isFalse);

    Storage.lock();
    expect(await Storage.readKeys(), isNull);
    expect(await Storage.needsUnlock(), isTrue);
    expect(await Storage.unlock('wrong'), isFalse);
    expect(await Storage.readKeys(), isNull);
    expect(await Storage.unlock('hunter2'), isTrue);
    final keys = await Storage.readKeys();
    expect(keys!.groq, 'gsk_secret_groq');
    expect(keys.tavily, 'tvly_secret_tavily');
  });

  test('changing the password re-encrypts the keys', () async {
    await Storage.setPassword('old');
    await Storage.writeKeys('g', 't');
    await Storage.setPassword('new');
    Storage.lock();
    expect(await Storage.unlock('old'), isFalse);
    expect(await Storage.unlock('new'), isTrue);
    expect((await Storage.readKeys())!.groq, 'g');
  });

  test('plaintext keys from an older build are encrypted on unlock', () async {
    await Storage.setPassword('pw');
    Storage.lock();
    secure.remove('resumeradar:keys_enc');
    secure['resumeradar:groq_key'] = 'old_groq';
    secure['resumeradar:tavily_key'] = 'old_tavily';
    expect(await Storage.needsUnlock(), isTrue);
    expect(await Storage.unlock('pw'), isTrue);
    expect((await Storage.readKeys())!.tavily, 'old_tavily');
    expect(secure.containsKey('resumeradar:groq_key'), isFalse);
    expect(secure.values.join('|').contains('old_groq'), isFalse);
  });
}
