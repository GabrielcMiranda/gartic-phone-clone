import 'package:firebase_database/firebase_database.dart';

import 'room_backend.dart';

class FirebaseRoomBackend implements RoomBackend {
  FirebaseRoomBackend(this._db);

  final FirebaseDatabase _db;

  @override
  Stream<RoomMap?> watch(String code) =>
      _db.ref('rooms/$code').onValue.map((e) => _asMap(e.snapshot.value));

  @override
  Future<RoomMap?> get(String code) async =>
      _asMap((await _db.ref('rooms/$code').get()).value);

  @override
  Future<void> set(String path, Object? value) => _db.ref(path).set(value);

  @override
  Future<bool> transact(
    String path,
    Object? Function(Object? current) update, {
    bool Function(Object? current)? abortIf,
  }) async {
    final result = await _db.ref(path).runTransaction((current) {
      if (abortIf?.call(current) ?? false) return Transaction.abort();
      return Transaction.success(update(current));
    }, applyLocally: false);
    return result.committed;
  }

  @override
  Future<void> onDisconnectSet(String path, Object? value) =>
      _db.ref(path).onDisconnect().set(value);

  @override
  Future<void> cancelOnDisconnect(String path) =>
      _db.ref(path).onDisconnect().cancel();

  @override
  Stream<bool> connected() =>
      _db.ref('.info/connected').onValue.map((e) => e.snapshot.value == true);

  @override
  Future<int> serverNow() async {
    final offset =
        (await _db.ref('.info/serverTimeOffset').once()).snapshot.value;
    return DateTime.now().millisecondsSinceEpoch +
        (offset is num ? offset.toInt() : 0);
  }

  RoomMap? _asMap(Object? value) =>
      value is Map ? value.cast<Object?, Object?>() : null;
}
