// Renders the app's real screens with sample data and writes PNGs to
// docs/screenshots/. The keys, jobs and résumé are fake and secure storage is an
// in-memory map. The only network use is google_fonts fetching the app's two
// fonts on the first run, as the app does.
//
// Run with:  RENDER_SCREENSHOTS=1 flutter test test/screenshots_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:resume_radar/api_client.dart';
import 'package:resume_radar/main.dart';
import 'package:resume_radar/models.dart';
import 'package:resume_radar/screens/results_screen.dart';
import 'package:resume_radar/storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _profile = ResumeProfile(
  fullName: 'Maya Chen',
  email: 'maya.chen@example.com',
  phone: '+1 555 0142',
  skills: ['Dart', 'Flutter', 'Kotlin', 'REST APIs', 'SQL', 'CI/CD', 'Figma'],
  experience: [
    Experience(
      company: 'Brightline Labs',
      role: 'Mobile Engineer',
      duration: '2021 - Present',
      description: 'Shipped a Flutter app used by 80k people and cut crash rate by 40 percent.',
    ),
    Experience(
      company: 'Northwind Apps',
      role: 'Junior Developer',
      duration: '2019 - 2021',
      description: 'Built Android features in Kotlin and set up the first CI pipeline.',
    ),
  ],
  education: [Education(institution: 'State University', degree: 'B.Sc. Computer Science', year: '2019')],
  projects: ['Open-source transit tracker', 'Résumé parser CLI'],
);

final _jobs = [
  Job(
    title: 'Senior Flutter Engineer',
    company: 'Lumen Health',
    location: 'Remote, US',
    workMode: 'Remote',
    matchScore: 94,
    matchReason: 'Your Flutter app at Brightline lines up with their patient-facing mobile product.',
    postedDate: '2 days ago',
    url: 'https://example.com/jobs/lumen-flutter',
  ),
  Job(
    title: 'Mobile Developer',
    company: 'Paperboat',
    location: 'Austin, TX',
    workMode: 'Hybrid',
    matchScore: 88,
    matchReason: 'Kotlin and Flutter experience plus CI setup match their small-team mobile stack.',
    postedDate: '4 days ago',
    url: 'https://example.com/jobs/paperboat-mobile',
  ),
  Job(
    title: 'Android Engineer',
    company: 'Harbor Transit',
    location: 'Seattle, WA',
    workMode: 'On-site',
    matchScore: 81,
    matchReason: 'Your open-source transit tracker is close to their core product.',
    postedDate: '1 week ago',
    url: 'https://example.com/jobs/harbor-android',
  ),
  Job(
    title: 'Software Engineer, Apps',
    company: 'Fieldnote',
    location: 'Remote, Canada',
    workMode: 'Remote',
    matchScore: 76,
    matchReason: 'Strong match on Dart and REST APIs; less overlap on their backend work.',
    postedDate: '1 week ago',
    url: 'https://example.com/jobs/fieldnote-apps',
  ),
];

class _FakeApi extends ApiClient {
  @override
  Future<List<Job>> matchJobs(ResumeProfile profile, List<String> locations, String jobType,
      {List<String> fields = const [], String postedWithin = 'month'}) async {
    return _jobs;
  }
}


/// flutter_test draws every font as solid boxes unless real ones are loaded.
/// The Material icon font comes from the Flutter SDK. Text fonts are fetched
/// by google_fonts itself, exactly as in the app, and cached under
/// .dart_tool/ so only the first run needs the network.
Future<void> _loadFonts() async {
  final sdk = Platform.environment['FLUTTER_ROOT'] ?? '/home/klaus/devtools/flutter';
  final bytes = await File('$sdk/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf').readAsBytes();
  final icons = FontLoader('MaterialIcons')..addFont(Future.value(ByteData.sublistView(bytes)));
  await icons.load();
}

/// google_fonts caches downloads through path_provider, which has no plugin in
/// tests, so point it at a folder inside .dart_tool.
void _mockPathProvider() {
  final dir = Directory('.dart_tool/google_fonts_cache')..createSync(recursive: true);
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
    const MethodChannel('plugins.flutter.io/path_provider'),
    (call) async => dir.absolute.path,
  );
}

final _boundary = GlobalKey();

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 300));
}

Future<void> _capture(WidgetTester tester, String name) async {
  // Tests draw elevation shadows as solid black unless this is switched off.
  debugDisableShadows = false;
  await _settle(tester);
  final boundary = _boundary.currentContext!.findRenderObject() as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 3);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('docs/screenshots/$name.png');
    await file.create(recursive: true);
    await file.writeAsBytes(data!.buffer.asUint8List());
  });
  debugDisableShadows = true;
}

Future<void> _pumpApp(WidgetTester tester) async {
  // Start the font downloads outside the test's fake clock, then wait for them,
  // so the first frame is drawn with real glyphs.
  await tester.runAsync(() async {
    for (final w in FontWeight.values) {
      GoogleFonts.bitter(fontWeight: w);
      GoogleFonts.specialElite(fontWeight: w);
    }
    await GoogleFonts.pendingFonts();
  });
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(RepaintBoundary(key: _boundary, child: const ResumeRadarApp()));
}

Future<void> _tab(WidgetTester tester, String label) async {
  await tester.tap(find.descendant(of: find.byType(BottomNavigationBar), matching: find.text(label)));
}

void main() {
  final enabled = Platform.environment['RENDER_SCREENSHOTS'] == '1';

  setUpAll(() async {
    if (enabled) await _loadFonts();
  });

  setUp(() {
    // google_fonts downloads through dart:io, which tests block by default.
    HttpOverrides.global = null;
    _mockPathProvider();
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    Storage.lock();
  });

  testWidgets('onboarding', (tester) async {
    await _pumpApp(tester);
    await _capture(tester, 'signup');
  }, skip: !enabled);

  testWidgets('app screens with sample data', (tester) async {
    await tester.runAsync(() async {
      await Storage.setPassword('sample-password');
      await Storage.writeKeys('gsk_sampleGroqKey000000000000', 'tvly-sampleTavilyKey0000000');
      await Storage.markOnboarded();
      await Storage.writeSavedProfile(_profile);
      await Storage.writePersonalInfo(const PersonalInfo(
        name: 'Maya Chen',
        email: 'maya.chen@example.com',
        phone: '+1 555 0142',
        roleLookingFor: 'Mobile Engineer',
      ));
      await Storage.saveJob(_jobs[1]);
      await Storage.saveJob(_jobs[0]);
    });

    await _pumpApp(tester);
    await _capture(tester, 'home');

    await _tab(tester, 'Profile');
    await _capture(tester, 'profile');

    await _tab(tester, 'Saved Jobs');
    await _capture(tester, 'saved');

    await _tab(tester, 'Account');
    await _capture(tester, 'account');

    await _tab(tester, 'Home');
    await tester.pump();
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    nav.push(MaterialPageRoute<void>(
      builder: (_) => ResultsScreen(
        profile: _profile,
        locations: const ['Remote', 'Austin'],
        jobType: 'Full-time',
        api: _FakeApi(),
      ),
    ));
    await _capture(tester, 'results');
  }, skip: !enabled);
}
