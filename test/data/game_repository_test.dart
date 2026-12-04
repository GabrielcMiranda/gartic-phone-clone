import 'package:casseb_phone/data/game_repository.dart';
import 'package:casseb_phone/game/game_rules.dart';
import 'package:casseb_phone/models/room.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes/fake_room_backend.dart';

void main() {
  late FakeRoomBackend backend;
  late GameRepository games;

  setUp(() {
    backend = FakeRoomBackend();
    games = GameRepository(backend);
  });

  Future<Room> read() async =>
      Room.fromMap('ABCDE', (await backend.get('ABCDE'))!);

  void seedLobby({bool bOnline = true}) => backend.write('rooms/ABCDE', {
    'status': 'lobby',
    'createdAt': 1,
    'players': {
      'a': {'name': 'Ana', 'joinedAt': 1, 'online': true},
      'b': {'name': 'Beto', 'joinedAt': 2, 'online': bOnline},
    },
  });

  void seedPlaying({
    int round = 0,
    int roundEndsAt = 61000,
    Map<String, Object?>? entries,
  }) => backend.write('rooms/ABCDE', {
    'status': 'playing',
    'createdAt': 1,
    'players': {
      'a': {'name': 'Ana', 'joinedAt': 1, 'online': true},
      'b': {'name': 'Beto', 'joinedAt': 2, 'online': true},
    },
    'order': {'p0': 'a', 'p1': 'b'},
    'round': round,
    'totalRounds': 3,
    'roundEndsAt': roundEndsAt,
    'entries': ?entries,
  });

  Map<String, Object?> text(String author, String content) => {
    'type': 'text',
    'authorId': author,
    'content': content,
  };

  group('start', () {
    test('inicia a partida com os jogadores online', () async {
      seedLobby();
      await games.start('ABCDE');
      final room = await read();
      expect(room.status, RoomStatus.playing);
      expect(room.order, ['a', 'b']);
      expect(room.round, 0);
      expect(room.totalRounds, 3);
      expect(room.roundEndsAt, backend.now + writeDurationMs);
      expect(room.players.length, 2);
    });

    test(
      'funciona quando a primeira tentativa da transação vem nula',
      () async {
        backend = FakeRoomBackend(firstAttemptNull: true);
        games = GameRepository(backend);
        seedLobby();
        await games.start('ABCDE');
        expect((await read()).status, RoomStatus.playing);
      },
    );

    test('com menos de 2 online a sala continua no lobby', () async {
      seedLobby(bOnline: false);
      await games.start('ABCDE');
      expect((await read()).status, RoomStatus.lobby);
    });

    test('não reinicia uma partida em andamento', () async {
      seedPlaying(round: 1);
      await games.start('ABCDE');
      expect((await read()).round, 1);
    });

    test('sala inexistente não cria nada', () async {
      await games.start('ZZZZZ');
      expect(await backend.get('ZZZZZ'), isNull);
    });
  });

  group('submit', () {
    test('grava a entrega na sequência certa da rodada', () async {
      seedPlaying();
      final room = await read();
      await games.submit(room: room, uid: 'b', content: 'um gato');
      final after = await read();
      final entry = after.entries[1]![0]!;
      expect(entry.authorId, 'b');
      expect(entry.type, EntryType.text);
      expect(entry.content, 'um gato');
    });

    test('na rodada de desenho usa a sequência deslocada', () async {
      seedPlaying(round: 1);
      final room = await read();
      await games.submit(room: room, uid: 'a', content: '[{"c":1}]');
      final after = await read();
      final entry = after.entries[1]![1]!;
      expect(entry.type, EntryType.drawing);
      expect(entry.authorId, 'a');
    });

    test('não sobrescreve uma entrega existente', () async {
      seedPlaying();
      final room = await read();
      await games.submit(room: room, uid: 'a', content: 'primeira');
      await games.submit(room: room, uid: 'a', content: 'segunda');
      expect((await read()).entries[0]![0]!.content, 'primeira');
    });

    test('não sobrescreve nem com a primeira tentativa nula', () async {
      backend = FakeRoomBackend(firstAttemptNull: true);
      games = GameRepository(backend);
      seedPlaying(
        entries: {
          'c0': {'r0': text('a', 'primeira')},
        },
      );
      await games.submit(room: await read(), uid: 'a', content: 'segunda');
      expect((await read()).entries[0]![0]!.content, 'primeira');
    });

    test('não aceita quem está fora de order', () async {
      seedPlaying();
      final room = await read();
      await games.submit(room: room, uid: 'intruso', content: 'oi');
      expect((await read()).entries, isEmpty);
    });

    test('não aceita entrega fora do jogo', () async {
      seedLobby();
      final room = await read();
      await games.submit(room: room, uid: 'a', content: 'oi');
      expect((await read()).entries, isEmpty);
    });

    test('limpa o texto: espaços, 80 caracteres e vazio padrão', () async {
      seedPlaying();
      final room = await read();
      await games.submit(room: room, uid: 'a', content: '  ${'x' * 100}  ');
      await games.submit(room: room, uid: 'b', content: '   ');
      final after = await read();
      expect(after.entries[0]![0]!.content, 'x' * 80);
      expect(after.entries[1]![0]!.content, emptyText);
    });
  });

  group('tryAdvance', () {
    final delivered = {
      'c0': {'r0': text('a', 'x')},
      'c1': {'r0': text('b', 'y')},
    };

    test('avança quando todos entregaram', () async {
      seedPlaying(entries: delivered);
      await games.tryAdvance(await read());
      final room = await read();
      expect(room.round, 1);
      expect(room.status, RoomStatus.playing);
      expect(room.roundEndsAt, backend.now + drawDurationMs);
      expect(room.players.length, 2);
      expect(room.order, ['a', 'b']);
    });

    test('duas chamadas com a mesma sala avançam uma rodada só', () async {
      seedPlaying(entries: delivered);
      final room = await read();
      await games.tryAdvance(room);
      await games.tryAdvance(room);
      expect((await read()).round, 1);
    });

    test('duas chamadas simultâneas avançam uma rodada só', () async {
      seedPlaying(entries: delivered);
      final room = await read();
      await Future.wait([games.tryAdvance(room), games.tryAdvance(room)]);
      expect((await read()).round, 1);
    });

    test('não avança se falta entrega dentro da tolerância', () async {
      seedPlaying(
        entries: {
          'c0': {'r0': text('a', 'x')},
        },
      );
      backend.now = 61000 + graceMs - 1;
      await games.tryAdvance(await read());
      expect((await read()).round, 0);
    });

    test('depois da tolerância preenche o que falta e avança', () async {
      seedPlaying(
        entries: {
          'c0': {'r0': text('a', 'x')},
        },
      );
      backend.now = 61000 + graceMs;
      await games.tryAdvance(await read());
      final room = await read();
      expect(room.round, 1);
      expect(room.entries[1]![0]!.content, emptyText);
      expect(room.entries[1]![0]!.authorId, 'b');
    });

    test('resposta atrasada não apaga o que já foi gravado', () async {
      seedPlaying(
        entries: {
          'c0': {'r0': text('a', 'x')},
        },
      );
      final stale = await read();
      backend.now = 61000 + graceMs;
      await games.tryAdvance(stale);
      await games.submit(room: stale, uid: 'b', content: 'tarde demais');
      final room = await read();
      expect(room.entries[1]![0]!.content, emptyText);
      expect(room.round, 1);
    });

    test('a última rodada leva ao álbum', () async {
      seedPlaying(
        round: 2,
        entries: {
          'c0': {'r2': text('a', 'x')},
          'c1': {'r2': text('b', 'y')},
        },
      );
      await games.tryAdvance(await read());
      final room = await read();
      expect(room.status, RoomStatus.album);
      expect(room.albumChain, 0);
    });

    test(
      'funciona quando a primeira tentativa da transação vem nula',
      () async {
        backend = FakeRoomBackend(firstAttemptNull: true);
        games = GameRepository(backend);
        seedPlaying(entries: delivered);
        await games.tryAdvance(await read());
        expect((await read()).round, 1);
      },
    );
  });

  group('álbum', () {
    void seedAlbum({int chain = 0}) => backend.write('rooms/ABCDE', {
      'status': 'album',
      'players': {
        'a': {'name': 'Ana', 'joinedAt': 1, 'online': true},
        'b': {'name': 'Beto', 'joinedAt': 2, 'online': true},
      },
      'order': {'p0': 'a', 'p1': 'b'},
      'round': 2,
      'totalRounds': 3,
      'albumChain': chain,
      'entries': {
        'c0': {'r0': text('a', 'x')},
      },
    });

    test('nextChain avança uma sequência e ignora chamada repetida', () async {
      seedAlbum();
      final room = await read();
      await games.nextChain(room);
      await games.nextChain(room);
      expect((await read()).albumChain, 1);
    });

    test('nextChain não passa da última sequência', () async {
      seedAlbum(chain: 1);
      await games.nextChain(await read());
      expect((await read()).albumChain, 1);
    });

    test(
      'playAgain volta ao lobby, apaga entradas e mantém jogadores',
      () async {
        seedAlbum(chain: 1);
        await games.playAgain(await read());
        final room = await read();
        expect(room.status, RoomStatus.lobby);
        expect(room.entries, isEmpty);
        expect(room.order, isEmpty);
        expect(room.round, 0);
        expect(room.albumChain, 0);
        expect(room.players.map((p) => p.name), ['Ana', 'Beto']);
      },
    );

    test('playAgain só vale no álbum', () async {
      seedPlaying(round: 1);
      await games.playAgain(await read());
      expect((await read()).status, RoomStatus.playing);
    });
  });
}
