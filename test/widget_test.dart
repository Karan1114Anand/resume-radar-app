import 'package:flutter_test/flutter_test.dart';

import 'package:resume_radar/main.dart';

void main() {
  testWidgets('App boots without crashing', (WidgetTester tester) async {
    await tester.pumpWidget(const ResumeRadarApp());
    await tester.pump();
  });
}
