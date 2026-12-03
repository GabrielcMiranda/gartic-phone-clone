import 'dart:math';

import 'package:casseb_phone/data/room_repository.dart';
import 'package:casseb_phone/models/room.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes/fake_room_backend.dart';

final _validCode = RegExp(r'^[ABCDEFGHJKMNPQRSTUVWXYZ23456789]{5}$');

Map<String, Object?> _player(String name, int joinedAt, {bool online = true}) =>
    {'name': name, 'joinedAt': joinedAt, 'online': online};

void _seedRoom(
  FakeRoomBackend backend,
  String code, {
  String status = 'lobby',
  int players = 1,
}) {
  backend.write('rooms/$code', {
    'status': status,
    'createdAt': 1,
    'players': {
      for (var i = 0; i < players; i++) 'u$i': _player('P$i', 10 + i),
    },
  });
}

void main() {
  group('createRoom', () {
    test('gera código válido e sala lobby com o criador online', () async {
      final backend = FakeRoomBackend();
      final repo = RoomRepository(backend, random: Random(1));

      final code = await repo.createRoom(uid: 'a', name: 'Ana');

      expect(code, matches(_validCode));
      final room = Room.fromMap(code, (await backend.get(code))!);
      expect(room.status, RoomStatus.lobby);
      expect(room.createdAt, backend.now);
      expect(room.players.single.id, 'a');
      expect(room.players.single.name, 'Ana');
      expect(room.players.single.online, isTrue);
      expect(room.players.single.joinedAt, backend.now);
    });

    test('troca o código quando ele já está em uso', () async {
      final backend = FakeRoomBackend(firstAttemptNull: true);
      final taken = await RoomRepository(
        backend,
        random: Random(7),
      ).createRoom(uid: 'x', name: 'X');

      final code = await RoomRepository(
        backend,
        random: Random(7),
      ).createRoom(uid: 'a', name: 'Ana');

      expect(code, isNot(taken));
      expect(code, matches(_validCode));
      expect(backend.read('rooms/$taken/players/x'), isNotNull);
      expect(backend.read('rooms/$taken/players/a'), isNull);
      expect(backend.read('rooms/$code/players/a'), isNotNull);
    });
  });

  test('normalizeCode remove espaços e usa maiúsculas', () {
    expect(normalizeCode(' ab c2d '), 'ABC2D');
  });

  group('joinRoom', () {
    test('lança notFound quando a sala não existe', () async {
      final repo = RoomRepository(FakeRoomBackend());
      expect(
        () => repo.joinRoom(code: 'ABCDE', uid: 'b', name: 'Bia'),
        throwsA(
          isA<RoomException>().having(
            (e) => e.error,
            'error',
            JoinError.notFound,
          ),
        ),
      );
    });

    test('lança full quando já há 8 jogadores', () async {
      final backend = FakeRoomBackend();
      _seedRoom(backend, 'ABCDE', players: 8);
      final repo = RoomRepository(backend);
      await expectLater(
        repo.joinRoom(code: 'ABCDE', uid: 'b', name: 'Bia'),
        throwsA(
          isA<RoomException>().having((e) => e.error, 'error', JoinError.full),
        ),
      );
      expect(backend.read('rooms/ABCDE/players/b'), isNull);
    });

    test('lança alreadyStarted quando a partida começou', () async {
      final backend = FakeRoomBackend();
      _seedRoom(backend, 'ABCDE', status: 'playing');
      await expectLater(
        RoomRepository(backend).joinRoom(code: 'ABCDE', uid: 'b', name: 'Bia'),
        throwsA(
          isA<RoomException>().having(
            (e) => e.error,
            'error',
            JoinError.alreadyStarted,
          ),
        ),
      );
    });

    test('entra com código digitado em minúsculas e com espaços', () async {
      final backend = FakeRoomBackend();
      _seedRoom(backend, 'ABCDE');
      backend.now = 500;
      await RoomRepository(
        backend,
      ).joinRoom(code: ' abc de ', uid: 'b', name: 'Bia');
      expect(backend.read('rooms/ABCDE/players/b'), _player('Bia', 500));
    });

    test('quem já está na sala volta mesmo com a partida iniciada', () async {
      final backend = FakeRoomBackend();
      _seedRoom(backend, 'ABCDE', status: 'playing', players: 2);
      backend.write('rooms/ABCDE/players/u1/online', false);
      backend.now = 999;

      await RoomRepository(
        backend,
      ).joinRoom(code: 'ABCDE', uid: 'u1', name: 'P1');

      expect(backend.read('rooms/ABCDE/players/u1'), _player('P1', 11));
    });

    test('quem entra junto e fica na posição 9 sai e recebe full', () async {
      final backend = FakeRoomBackend();
      _seedRoom(backend, 'ABCDE', players: 7);
      final repo = RoomRepository(backend);

      final results = await Future.wait([
        repo
            .joinRoom(code: 'ABCDE', uid: 'y', name: 'Y')
            .then<Object>((_) => 'ok', onError: (Object e) => e),
        repo
            .joinRoom(code: 'ABCDE', uid: 'z', name: 'Z')
            .then<Object>((_) => 'ok', onError: (Object e) => e),
      ]);

      expect(results[0], 'ok');
      expect(
        results[1],
        isA<RoomException>().having((e) => e.error, 'error', JoinError.full),
      );
      final room = Room.fromMap('ABCDE', (await backend.get('ABCDE'))!);
      expect(room.players, hasLength(8));
      expect(room.players.map((p) => p.id), isNot(contains('z')));
    });
  });

  group('leaveRoom', () {
    test('no lobby remove o jogador', () async {
      final backend = FakeRoomBackend();
      _seedRoom(backend, 'ABCDE', players: 2);
      await RoomRepository(backend).leaveRoom(code: 'ABCDE', uid: 'u1');
      expect(backend.read('rooms/ABCDE/players/u1'), isNull);
      expect(backend.read('rooms/ABCDE/players/u0'), isNotNull);
    });

    test('no lobby o último a sair encerra a sala', () async {
      final backend = FakeRoomBackend();
      _seedRoom(backend, 'ABCDE');
      await RoomRepository(backend).leaveRoom(code: 'ABCDE', uid: 'u0');
      expect(backend.read('rooms/ABCDE'), isNull);
    });

    test('durante a partida só marca offline', () async {
      final backend = FakeRoomBackend();
      _seedRoom(backend, 'ABCDE', status: 'playing', players: 2);
      await RoomRepository(backend).leaveRoom(code: 'ABCDE', uid: 'u1');
      expect(
        backend.read('rooms/ABCDE/players/u1'),
        _player('P1', 11, online: false),
      );
    });
  });

  test('watchRoom emite a sala e null quando ela some', () async {
    final backend = FakeRoomBackend();
    _seedRoom(backend, 'ABCDE');
    final rooms = RoomRepository(backend).watchRoom('ABCDE');
    final seen = <Room?>[];
    final sub = rooms.listen(seen.add);
    await pumpEventQueue();
    backend.write('rooms/ABCDE', null);
    await pumpEventQueue();
    await sub.cancel();
    expect(seen.first?.players.single.id, 'u0');
    expect(seen.last, isNull);
  });
}
