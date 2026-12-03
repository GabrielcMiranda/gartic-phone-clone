import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/crash_reporter.dart';

class CrashTestPanel extends StatelessWidget {
  const CrashTestPanel({required this.reporter, super.key});

  final CrashReporter reporter;

  Future<void> _recordNonFatal(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      throw StateError('Erro não fatal de teste');
    } catch (e, s) {
      await reporter.recordError(e, s);
    }
    messenger.showSnackBar(
      const SnackBar(content: Text('Erro não fatal registrado')),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!kDebugMode) return const SizedBox.shrink();
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        OutlinedButton(
          onPressed: () => _recordNonFatal(context),
          child: const Text('Registrar erro não fatal'),
        ),
        OutlinedButton(
          onPressed: () => FirebaseCrashlytics.instance.crash(),
          child: const Text('Forçar crash'),
        ),
      ],
    );
  }
}
