import 'package:casseb_phone/core/crash_reporter.dart';

class RecordedError {
  const RecordedError(this.error, this.fatal);

  final Object error;
  final bool fatal;
}

class FakeCrashReporter implements CrashReporter {
  final List<RecordedError> errors = [];
  final List<String> logs = [];
  final Map<String, Object> keys = {};

  @override
  Future<void> recordError(Object e, StackTrace s, {bool fatal = false}) async {
    errors.add(RecordedError(e, fatal));
  }

  @override
  void log(String message) => logs.add(message);

  @override
  Future<void> setKey(String key, Object value) async => keys[key] = value;
}
