import 'dart:async';

import 'package:casseb_phone/data/session.dart';

class FakeSession implements Session {
  FakeSession({this.uid = 'me'});

  final String uid;
  Object? error;
  bool hang = false;

  @override
  Future<String> ensureSignedIn() async {
    if (hang) return Completer<String>().future;
    if (error case final Object e) throw e;
    return uid;
  }
}
