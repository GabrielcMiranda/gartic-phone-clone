enum RoomStatus { lobby, playing, album }

enum EntryType { text, drawing }

class Player {
  const Player({
    required this.id,
    required this.name,
    required this.joinedAt,
    required this.online,
  });

  factory Player.fromMap(String id, Map<Object?, Object?> map) => Player(
    id: id,
    name: _str(map['name']),
    joinedAt: _int(map['joinedAt']),
    online: map['online'] == true,
  );

  final String id;
  final String name;
  final int joinedAt;
  final bool online;

  Map<String, Object?> toMap() => {
    'name': name,
    'joinedAt': joinedAt,
    'online': online,
  };
}

class Entry {
  const Entry({
    required this.type,
    required this.authorId,
    required this.content,
  });

  factory Entry.fromMap(Map<Object?, Object?> map) => Entry(
    type: EntryType.values.asNameMap()[map['type']] ?? EntryType.text,
    authorId: _str(map['authorId']),
    content: _str(map['content']),
  );

  final EntryType type;
  final String authorId;
  final String content;

  Map<String, Object?> toMap() => {
    'type': type.name,
    'authorId': authorId,
    'content': content,
  };
}

class Room {
  Room({
    required this.code,
    this.status = RoomStatus.lobby,
    this.createdAt = 0,
    List<Player> players = const [],
    this.order = const [],
    this.round = 0,
    this.totalRounds = 0,
    this.roundEndsAt = 0,
    this.entries = const {},
    this.albumChain = 0,
  }) : players = [...players]..sort(_byArrival);

  factory Room.fromMap(String code, Map<Object?, Object?> map) {
    final order = _indexed(map['order']);
    return Room(
      code: code,
      status: RoomStatus.values.asNameMap()[map['status']] ?? RoomStatus.lobby,
      createdAt: _int(map['createdAt']),
      players: [
        for (final e in _map(map['players']).entries)
          Player.fromMap(e.key as String, _map(e.value)),
      ],
      order: [
        for (final i in order.keys.toList()..sort())
          if (order[i] case final String id) id,
      ],
      round: _int(map['round']),
      totalRounds: _int(map['totalRounds']),
      roundEndsAt: _int(map['roundEndsAt']),
      entries: {
        for (final c in _indexed(map['entries']).entries)
          c.key: {
            for (final r in _indexed(c.value).entries)
              r.key: Entry.fromMap(_map(r.value)),
          },
      },
      albumChain: _int(map['albumChain']),
    );
  }

  final String code;
  final RoomStatus status;
  final int createdAt;
  final List<Player> players;
  final List<String> order;
  final int round;
  final int totalRounds;
  final int roundEndsAt;
  final Map<int, Map<int, Entry>> entries;
  final int albumChain;

  String? get hostId => players.where((p) => p.online).firstOrNull?.id;

  Map<String, Object?> toMap() => {
    'status': status.name,
    'createdAt': createdAt,
    'players': {for (final p in players) p.id: p.toMap()},
    'order': {for (final (i, id) in order.indexed) 'p$i': id},
    'round': round,
    'totalRounds': totalRounds,
    'roundEndsAt': roundEndsAt,
    'entries': {
      for (final c in entries.entries)
        'c${c.key}': {
          for (final r in c.value.entries) 'r${r.key}': r.value.toMap(),
        },
    },
    'albumChain': albumChain,
  };
}

int _byArrival(Player a, Player b) {
  final byTime = a.joinedAt.compareTo(b.joinedAt);
  return byTime != 0 ? byTime : a.id.compareTo(b.id);
}

int _int(Object? value) => value is num ? value.toInt() : 0;

String _str(Object? value) => value is String ? value : '';

Map<Object?, Object?> _map(Object? value) =>
    value is Map ? value.cast<Object?, Object?>() : const {};

Map<int, Object?> _indexed(Object? value) => {
  for (final e in _map(value).entries)
    if (_index(e.key) case final int i) i: e.value,
};

int? _index(Object? key) =>
    key is String && key.length > 1 ? int.tryParse(key.substring(1)) : null;
