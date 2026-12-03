import 'package:firebase_crashlytics/firebase_crashlytics.dart';

abstract class CrashReporter {
  Future<void> recordError(Object e, StackTrace s, {bool fatal = false});

  void log(String message);

  Future<void> setKey(String key, Object value);
}

class FirebaseCrashReporter implements CrashReporter {
  FirebaseCrashReporter(this._crashlytics);

  final FirebaseCrashlytics _crashlytics;

  @override
  Future<void> recordError(Object e, StackTrace s, {bool fatal = false}) {
    return _crashlytics.recordError(e, s, fatal: fatal);
  }

  @override
  void log(String message) => _crashlytics.log(message);

  @override
  Future<void> setKey(String key, Object value) {
    return _crashlytics.setCustomKey(key, value);
  }
}
