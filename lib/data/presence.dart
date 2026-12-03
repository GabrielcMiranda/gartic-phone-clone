import 'dart:async';

import 'room_backend.dart';

class Presence {
  Presence(this._backend);

  final RoomBackend _backend;
  StreamSubscription<bool>? _subscription;
  String? _path;

  void start(String code, String uid) {
    _subscription?.cancel();
    final path = 'rooms/$code/players/$uid/online';
    _path = path;
    _subscription = _backend.connected().listen((connected) async {
      if (!connected) return;
      try {
        await _backend.onDisconnectSet(path, false);
        if (_path != path) return;
        await _backend.set(path, true);
      } catch (_) {}
    });
  }

  Future<void> stop() async {
    unawaited(_subscription?.cancel());
    _subscription = null;
    final path = _path;
    _path = null;
    if (path != null) {
      try {
        await _backend.cancelOnDisconnect(path);
      } catch (_) {}
    }
  }
}
