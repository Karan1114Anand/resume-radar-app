import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:resume_radar/models.dart';
import 'package:resume_radar/screens/preferences_screen.dart';
import 'package:resume_radar/screens/results_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _profile = ResumeProfile(
    fullName: 'Sample Person', email: '', phone: '', skills: [], experience: [], education: [], projects: []);

const _cityBox = Key('city-input');
const _fieldBox = Key('field-input');

Future<ResultsScreen> _submit(WidgetTester tester) async {
  final button = find.text('Find matching jobs');
  await tester.pumpAndSettle(); // let a focused field finish scrolling itself into view
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
  return tester.widget<ResultsScreen>(find.byType(ResultsScreen));
}

Future<void> _open(WidgetTester tester) async {
  FlutterSecureStorage.setMockInitialValues({});
  SharedPreferences.setMockInitialValues({});
  await tester.pumpWidget(MaterialApp(
      // The default sparkle splash needs a shader this SDK cannot load in tests.
      theme: ThemeData(splashFactory: InkRipple.splashFactory),
      home: PreferencesScreen(profile: _profile)));
}

void main() {
  testWidgets('a typed city counts even without pressing enter', (tester) async {
    await _open(tester);
    await tester.enterText(find.byKey(_cityBox), 'Coimbatore');
    expect((await _submit(tester)).locations, ['Remote', 'Coimbatore']);
  });

  testWidgets('typing suggests cities and tapping one adds it', (tester) async {
    await _open(tester);
    await tester.enterText(find.byKey(_cityBox), 'Ber');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Berlin').last);
    await tester.pumpAndSettle();
    expect((await _submit(tester)).locations, ['Remote', 'Berlin']);
  });

  testWidgets('a typed field of work is used', (tester) async {
    await _open(tester);
    await tester.ensureVisible(find.byKey(_fieldBox));
    await tester.enterText(find.byKey(_fieldBox), 'Actuarial Science');
    expect((await _submit(tester)).fields, ['Actuarial Science']);
  });

  Future<void> pick(WidgetTester tester, String label) async {
    await tester.ensureVisible(find.text(label));
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }

  testWidgets('several fields can be picked, typed ones too', (tester) async {
    await _open(tester);
    await pick(tester, 'Data Science');
    await pick(tester, 'NLP');
    await tester.ensureVisible(find.byKey(_fieldBox));
    await tester.enterText(find.byKey(_fieldBox), 'Actuarial Science');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(_fieldBox), 'Economics');
    expect((await _submit(tester)).fields, ['data-science', 'nlp', 'Actuarial Science', 'Economics']);
  });

  testWidgets('tapping a picked field removes it and Auto-detect clears all', (tester) async {
    await _open(tester);
    await pick(tester, 'Data Science');
    await pick(tester, 'NLP');
    await pick(tester, 'Data Science');
    await pick(tester, 'GenAI / LLM');
    await pick(tester, 'Auto-detect');
    await pick(tester, 'Computer Vision');
    expect((await _submit(tester)).fields, ['cv']);
  });

  testWidgets('no more than four fields', (tester) async {
    await _open(tester);
    for (final label in ['GenAI / LLM', 'Machine Learning', 'Data Science', 'NLP', 'Backend / API']) {
      await pick(tester, label);
    }
    expect((await _submit(tester)).fields, ['genai', 'ml', 'data-science', 'nlp']);
  });

  testWidgets('there are many more fields and cities to pick from', (tester) async {
    await _open(tester);
    expect(jobProfiles.length, greaterThanOrEqualTo(30));
    expect(quickCities.length, greaterThanOrEqualTo(20));
    expect(find.text('+ Chennai'), findsOneWidget);
  });

  testWidgets('long lists start folded and open on request', (tester) async {
    await _open(tester);
    expect(find.text('Cybersecurity'), findsNothing);
    expect(find.text('+ Tokyo'), findsNothing);
    for (final label in ['More fields', 'More cities']) {
      await tester.ensureVisible(find.text(label));
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }
    expect(find.text('+ Tokyo'), findsOneWidget);

    // A pick from the long list stays on show after folding it again.
    await tester.ensureVisible(find.text('Cybersecurity'));
    await tester.tap(find.text('Cybersecurity'));
    await tester.ensureVisible(find.text('Fewer fields'));
    await tester.tap(find.text('Fewer fields'));
    await tester.pumpAndSettle();
    expect(find.text('Cybersecurity'), findsOneWidget);
    expect((await _submit(tester)).fields, ['security']);
  });

  testWidgets('posted-within defaults to the past month and can be changed', (tester) async {
    await _open(tester);
    await tester.ensureVisible(find.text('Past week'));
    await tester.tap(find.text('Past week'));
    await tester.pump();
    expect((await _submit(tester)).postedWithin, 'week');
  });
}
