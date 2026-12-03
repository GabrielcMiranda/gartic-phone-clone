import 'dart:math';

import '../models/room.dart';
import 'room_backend.dart';

const codeAlphabet = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
const codeLength = 5;
const maxPlayers = 8;

String normalizeCode(String raw) =>
    raw.replaceAll(RegExp(r'\s'), '').toUpperCase();

enum JoinError { notFound, full, alreadyStarted }

class RoomException implements Exception {
  const RoomException(this.error);

  final JoinError error;

  @override
  String toString() => 'RoomException(${error.name})';
}

class RoomRepository {
  RoomRepository(this._backend, {Random? random})
    : _random = random ?? Random.secure();

  final RoomBackend _backend;
  final Random _random;

  Future<String> createRoom({required String uid, required String name}) async {
    while (true) {
      final code = _newCode();
      if (await _backend.get(code) != null) continue;
      final now = await _backend.serverNow();
      final room = {
        'status': RoomStatus.lobby.name,
        'createdAt': now,
        'players': {
          uid: {'name': name, 'joinedAt': now, 'online': true},
        },
      };
      final created = await _backend.transact(
        'rooms/$code',
        (current) => current ?? room,
        abortIf: (current) => current != null,
      );
      if (created) return code;
    }
  }

  Future<void> joinRoom({
    required String code,
    required String uid,
    required String name,
  }) async {
    final normalized = normalizeCode(code);
    final room = await _read(normalized);
    if (room == null) throw const RoomException(JoinError.notFound);
    final playerPath = 'rooms/$normalized/players/$uid';
    if (room.players.any((p) => p.id == uid)) {
      await _backend.set('$playerPath/online', true);
      return;
    }
    if (room.status != RoomStatus.lobby) {
      throw const RoomException(JoinError.alreadyStarted);
    }
    if (room.players.length >= maxPlayers) {
      throw const RoomException(JoinError.full);
    }
    await _backend.set(playerPath, {
      'name': name,
      'joinedAt': await _backend.serverNow(),
      'online': true,
    });
    final after = await _read(normalized);
    final position = after?.players.indexWhere((p) => p.id == uid) ?? -1;
    if (position >= maxPlayers) {
      await _backend.set(playerPath, null);
      throw const RoomException(JoinError.full);
    }
  }

  Future<void> leaveRoom({required String code, required String uid}) async {
    final room = await _read(code);
    if (room == null) return;
    if (room.status != RoomStatus.lobby) {
      await _backend.set('rooms/$code/players/$uid/online', false);
    } else if (room.players.every((p) => p.id == uid)) {
      await _backend.set('rooms/$code', null);
    } else {
      await _backend.set('rooms/$code/players/$uid', null);
    }
  }

  Stream<Room?> watchRoom(String code) => _backend
      .watch(code)
      .map((map) => map == null ? null : Room.fromMap(code, map));

  Future<Room?> _read(String code) async {
    final map = await _backend.get(code);
    return map == null ? null : Room.fromMap(code, map);
  }

  String _newCode() => String.fromCharCodes([
    for (var i = 0; i < codeLength; i++)
      codeAlphabet.codeUnitAt(_random.nextInt(codeAlphabet.length)),
  ]);
}
