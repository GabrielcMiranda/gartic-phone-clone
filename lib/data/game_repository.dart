import '../game/game_rules.dart';
import '../models/room.dart';
import 'room_backend.dart';

const _gameKeys = [
  'status',
  'order',
  'round',
  'totalRounds',
  'roundEndsAt',
  'entries',
  'albumChain',
];

class GameRepository {
  GameRepository(this._backend);

  final RoomBackend _backend;

  Future<void> start(String code) async {
    final now = await _backend.serverNow();
    await _mutate(code, (room) {
      if (room.status != RoomStatus.lobby) return null;
      final next = startGame(room, now);
      return identical(next, room) ? null : next;
    });
  }

  Future<void> submit({
    required Room room,
    required String uid,
    required String content,
  }) async {
    if (room.status != RoomStatus.playing) return;
    final index = room.order.indexOf(uid);
    if (index < 0) return;
    final round = room.round;
    final type = typeForRound(round);
    final chain = chainFor(index, round, room.order.length);
    final entry = Entry(
      type: type,
      authorId: uid,
      content: _clean(type, content),
    ).toMap();
    await _backend.transact(
      'rooms/${room.code}/entries/c$chain/r$round',
      (current) => current ?? entry,
      abortIf: (current) => current != null,
    );
  }

  Future<void> tryAdvance(Room room) async {
    final now = await _backend.serverNow();
    await _mutate(
      room.code,
      (current) => advance(current, expectedRound: room.round, now: now),
    );
  }

  Future<void> nextChain(Room room) async {
    await _mutate(
      room.code,
      (current) => nextAlbumChain(current, expectedChain: room.albumChain),
    );
  }

  Future<void> playAgain(Room room) async {
    await _mutate(room.code, backToLobby);
  }

  Future<bool> _mutate(String code, Room? Function(Room room) change) {
    return _backend.transact(
      'rooms/$code',
      (current) {
        final room = _parse(code, current);
        if (room == null) return current;
        final next = change(room);
        return next == null ? current : _merge(current, next);
      },
      abortIf: (current) {
        final room = _parse(code, current);
        return room != null && change(room) == null;
      },
    );
  }

  Room? _parse(String code, Object? current) => current is Map
      ? Room.fromMap(code, current.cast<Object?, Object?>())
      : null;

  Map<String, Object?> _merge(Object? current, Room next) {
    final base = <String, Object?>{
      if (current is Map)
        for (final e in current.entries) e.key as String: e.value,
    };
    final fresh = next.toMap();
    for (final key in _gameKeys) {
      base[key] = fresh[key];
    }
    return base;
  }

  String _clean(EntryType type, String content) {
    if (type == EntryType.drawing) {
      return content.isEmpty ? emptyDrawing : content;
    }
    final text = String.fromCharCodes(
      content.trim().runes.take(maxEntryLength),
    );
    return text.isEmpty ? emptyText : text;
  }
}
