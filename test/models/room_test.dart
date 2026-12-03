import 'package:casseb_phone/models/room.dart';
import 'package:flutter_test/flutter_test.dart';

Map<Object?, Object?> fullMap() => {
  'status': 'playing',
  'createdAt': 10,
  'players': {
    'a': {'name': 'Ana', 'joinedAt': 10, 'online': true},
    'b': {'name': 'Bia', 'joinedAt': 20, 'online': false},
  },
  'order': {'p0': 'a', 'p1': 'b'},
  'round': 1,
  'totalRounds': 3,
  'roundEndsAt': 5000,
  'entries': {
    'c0': {
      'r0': {'type': 'text', 'authorId': 'a', 'content': 'gato'},
      'r1': {'type': 'drawing', 'authorId': 'b', 'content': '[]'},
    },
  },
  'albumChain': 0,
};

Player player(String id, int joinedAt, {bool online = true}) =>
    Player(id: id, name: id, joinedAt: joinedAt, online: online);

void main() {
  test('fromMap seguido de toMap preserva os dados', () {
    expect(Room.fromMap('ABCDE', fullMap()).toMap(), fullMap());
  });

  test('lê os campos', () {
    final room = Room.fromMap('ABCDE', fullMap());
    expect(room.code, 'ABCDE');
    expect(room.status, RoomStatus.playing);
    expect(room.order, ['a', 'b']);
    expect(room.entries[0]![1]!.type, EntryType.drawing);
    expect(room.entries[0]![1]!.authorId, 'b');
  });

  test('campos ausentes viram valores vazios', () {
    final room = Room.fromMap('ABCDE', {'status': 'lobby'});
    expect(room.createdAt, 0);
    expect(room.players, isEmpty);
    expect(room.order, isEmpty);
    expect(room.entries, isEmpty);
    expect(
      [room.round, room.totalRounds, room.roundEndsAt, room.albumChain],
      [0, 0, 0, 0],
    );
  });

  test('ordem com mais de um dígito segue o número', () {
    final ids = [for (var i = 0; i < 12; i++) 'u$i'];
    final order = {for (var i = 11; i >= 0; i--) 'p$i': ids[i]};
    expect(Room.fromMap('ABCDE', {'order': order}).order, ids);
  });

  test('jogadores ordenados por entrada e depois por id', () {
    final room = Room(
      code: 'ABCDE',
      players: [player('z', 5), player('c', 9), player('b', 5)],
    );
    expect(room.players.map((p) => p.id), ['b', 'z', 'c']);
  });

  group('hostId', () {
    test('é o online que entrou primeiro', () {
      final room = Room(code: 'A', players: [player('b', 2), player('a', 1)]);
      expect(room.hostId, 'a');
    });

    test('passa ao seguinte se o primeiro cair', () {
      final room = Room(
        code: 'A',
        players: [player('a', 1, online: false), player('b', 2)],
      );
      expect(room.hostId, 'b');
    });

    test('é nulo sem ninguém online', () {
      final room = Room(code: 'A', players: [player('a', 1, online: false)]);
      expect(room.hostId, isNull);
    });
  });
}
