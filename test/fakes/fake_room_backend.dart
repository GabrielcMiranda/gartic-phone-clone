import 'dart:async';

import 'package:casseb_phone/data/room_backend.dart';

class FakeRoomBackend implements RoomBackend {
  FakeRoomBackend({this.firstAttemptNull = false});

  final bool firstAttemptNull;
  final Map<String, Object?> root = {};
  final Map<String, Object?> pendingOnDisconnect = {};
  final List<String> calls = [];
  final StreamController<void> _changes = StreamController.broadcast();
  final StreamController<bool> _connected = StreamController.broadcast();
  int now = 1000;
  int transactions = 0;

  @override
  Stream<RoomMap?> watch(String code) {
    late final StreamController<RoomMap?> controller;
    StreamSubscription<void>? sub;
    RoomMap? snapshot() => _copy(read('rooms/$code')) as RoomMap?;
    controller = StreamController(
      onListen: () {
        controller.add(snapshot());
        sub = _changes.stream.listen((_) => controller.add(snapshot()));
      },
      onCancel: () => sub?.cancel(),
    );
    return controller.stream;
  }

  @override
  Future<RoomMap?> get(String code) async {
    return _copy(read('rooms/$code')) as RoomMap?;
  }

  @override
  Future<void> set(String path, Object? value) async {
    calls.add('set $path $value');
    write(path, value);
  }

  @override
  Future<bool> transact(
    String path,
    Object? Function(Object? current) update, {
    bool Function(Object? current)? abortIf,
  }) async {
    transactions++;
    if (firstAttemptNull && read(path) != null) {
      if (abortIf?.call(null) ?? false) return false;
      update(null);
    }
    final current = _copy(read(path));
    if (abortIf?.call(current) ?? false) return false;
    write(path, update(current));
    return true;
  }

  @override
  Future<void> onDisconnectSet(String path, Object? value) async {
    calls.add('onDisconnectSet $path $value');
    pendingOnDisconnect[path] = value;
  }

  @override
  Future<void> cancelOnDisconnect(String path) async {
    calls.add('cancelOnDisconnect $path');
    pendingOnDisconnect.remove(path);
  }

  @override
  Stream<bool> connected() => _connected.stream;

  @override
  Future<int> serverNow() async => now;

  void setConnected(bool value) {
    if (!value) {
      for (final e in pendingOnDisconnect.entries) {
        write(e.key, e.value);
      }
      pendingOnDisconnect.clear();
    }
    _connected.add(value);
  }

  Object? read(String path) {
    Object? node = root;
    for (final key in path.split('/')) {
      if (node is! Map) return null;
      node = node[key];
    }
    return node;
  }

  void write(String path, Object? value) {
    final keys = path.split('/');
    var node = root;
    for (final key in keys.take(keys.length - 1)) {
      node = (node[key] ??= <String, Object?>{}) as Map<String, Object?>;
    }
    if (value == null) {
      node.remove(keys.last);
    } else {
      node[keys.last] = _copy(value);
    }
    _prune(root);
    _changes.add(null);
  }

  bool _prune(Map<String, Object?> map) {
    map.removeWhere((_, v) => v is Map<String, Object?> && _prune(v));
    return map.isEmpty;
  }

  Object? _copy(Object? value) => value is Map
      ? <String, Object?>{
          for (final e in value.entries) e.key as String: _copy(e.value),
        }
      : value;
}
