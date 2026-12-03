import 'package:flutter/material.dart';

import 'core/crash_reporter.dart';
import 'features/debug/crash_test_panel.dart';

class CassebPhoneApp extends StatelessWidget {
  const CassebPhoneApp({required this.reporter, super.key});

  final CrashReporter reporter;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'casseb-phone',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
      ),
      home: Scaffold(
        appBar: AppBar(title: const Text('casseb-phone')),
        body: Center(child: CrashTestPanel(reporter: reporter)),
      ),
    );
  }
}
