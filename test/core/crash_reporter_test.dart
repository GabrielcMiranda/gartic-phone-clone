import 'package:casseb_phone/features/debug/crash_test_panel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes/fake_crash_reporter.dart';

void main() {
  testWidgets('registra erro não fatal', (tester) async {
    final reporter = FakeCrashReporter();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: CrashTestPanel(reporter: reporter)),
      ),
    );

    await tester.tap(find.text('Registrar erro não fatal'));
    await tester.pump();

    expect(reporter.errors, hasLength(1));
    expect(reporter.errors.single.fatal, isFalse);
    expect(find.text('Forçar crash'), findsOneWidget);
  });
}
