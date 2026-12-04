import '../data/room_repository.dart' show maxPlayers;
import '../models/room.dart';

const int writeDurationMs = 60000;
const int drawDurationMs = 90000;
const int graceMs = 5000;
const int minRounds = 3;
const int maxEntryLength = 80;
const String emptyText = '(sem resposta)';
const String emptyDrawing = '[]';

int totalRoundsFor(int players) => players < minRounds ? minRounds : players;

EntryType typeForRound(int round) =>
    round.isEven ? EntryType.text : EntryType.drawing;

int chainFor(int playerIndex, int round, int players) =>
    (playerIndex + round) % players;

int durationMs(EntryType type) =>
    type == EntryType.text ? writeDurationMs : drawDurationMs;

String emptyContentFor(EntryType type) =>
    type == EntryType.text ? emptyText : emptyDrawing;

Room startGame(Room room, int now) {
  final order = [
    for (final p in room.players)
      if (p.online) p.id,
  ].take(maxPlayers).toList();
  if (order.length < 2) return room;
  return _copy(
    room,
    status: RoomStatus.playing,
    order: order,
    round: 0,
    totalRounds: totalRoundsFor(order.length),
    roundEndsAt: now + durationMs(typeForRound(0)),
    entries: const {},
    albumChain: 0,
  );
}

Room? advance(Room room, {required int expectedRound, required int now}) {
  if (room.status != RoomStatus.playing || room.round != expectedRound) {
    return null;
  }
  final players = room.order.length;
  if (players == 0) return null;
  final round = room.round;
  final missing = [
    for (var i = 0; i < players; i++)
      if (room.entries[chainFor(i, round, players)]?[round] == null) i,
  ];
  if (missing.isNotEmpty && now < room.roundEndsAt + graceMs) return null;
  final type = typeForRound(round);
  final entries = {
    for (final chain in room.entries.entries) chain.key: {...chain.value},
  };
  for (final i in missing) {
    final chain = chainFor(i, round, players);
    (entries[chain] ??= {})[round] = Entry(
      type: type,
      authorId: room.order[i],
      content: emptyContentFor(type),
    );
  }
  if (round + 1 >= room.totalRounds) {
    return _copy(
      room,
      status: RoomStatus.album,
      entries: entries,
      albumChain: 0,
    );
  }
  return _copy(
    room,
    round: round + 1,
    roundEndsAt: now + durationMs(typeForRound(round + 1)),
    entries: entries,
  );
}

Room? nextAlbumChain(Room room, {required int expectedChain}) {
  if (room.status != RoomStatus.album || room.albumChain != expectedChain) {
    return null;
  }
  if (room.albumChain >= room.order.length - 1) return null;
  return _copy(room, albumChain: room.albumChain + 1);
}

Room? backToLobby(Room room) {
  if (room.status != RoomStatus.album) return null;
  return _copy(
    room,
    status: RoomStatus.lobby,
    order: const [],
    round: 0,
    totalRounds: 0,
    roundEndsAt: 0,
    entries: const {},
    albumChain: 0,
  );
}

Room _copy(
  Room room, {
  RoomStatus? status,
  List<String>? order,
  int? round,
  int? totalRounds,
  int? roundEndsAt,
  Map<int, Map<int, Entry>>? entries,
  int? albumChain,
}) => Room(
  code: room.code,
  status: status ?? room.status,
  createdAt: room.createdAt,
  players: room.players,
  order: order ?? room.order,
  round: round ?? room.round,
  totalRounds: totalRounds ?? room.totalRounds,
  roundEndsAt: roundEndsAt ?? room.roundEndsAt,
  entries: entries ?? room.entries,
  albumChain: albumChain ?? room.albumChain,
);
