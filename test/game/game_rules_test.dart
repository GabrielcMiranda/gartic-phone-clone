import 'package:casseb_phone/game/game_rules.dart';
import 'package:casseb_phone/models/room.dart';
import 'package:flutter_test/flutter_test.dart';

Player _player(String id, int joinedAt, {bool online = true}) =>
    Player(id: id, name: id.toUpperCase(), joinedAt: joinedAt, online: online);

Entry _entry(EntryType type, String author, String content) =>
    Entry(type: type, authorId: author, content: content);

Room _playing({
  int round = 0,
  int totalRounds = 3,
  int roundEndsAt = 61000,
  Map<int, Map<int, Entry>> entries = const {},
}) => Room(
  code: 'ABCDE',
  status: RoomStatus.playing,
  players: [_player('a', 1), _player('b', 2)],
  order: const ['a', 'b'],
  round: round,
  totalRounds: totalRounds,
  roundEndsAt: roundEndsAt,
  entries: entries,
);

void main() {
  group('constantes e funções simples', () {
    test('totalRoundsFor usa o maior entre 3 e o número de jogadores', () {
      expect(totalRoundsFor(2), 3);
      expect(totalRoundsFor(3), 3);
      expect(totalRoundsFor(8), 8);
    });

    test('rodada par é texto e ímpar é desenho', () {
      expect(typeForRound(0), EntryType.text);
      expect(typeForRound(1), EntryType.drawing);
      expect(typeForRound(2), EntryType.text);
      expect(typeForRound(7), EntryType.drawing);
    });

    test('durações: 60 s para escrever e 90 s para desenhar', () {
      expect(durationMs(EntryType.text), 60000);
      expect(durationMs(EntryType.drawing), 90000);
    });

    test('em cada rodada, cada jogador recebe uma sequência diferente', () {
      for (var players = 2; players <= 8; players++) {
        for (var round = 0; round < totalRoundsFor(players); round++) {
          final chains = {
            for (var i = 0; i < players; i++) chainFor(i, round, players),
          };
          expect(chains.length, players);
        }
      }
    });

    test('cada sequência passa por todos os jogadores sem repetir', () {
      for (var players = 3; players <= 8; players++) {
        for (var i = 0; i < players; i++) {
          final chains = [
            for (var round = 0; round < players; round++)
              chainFor(i, round, players),
          ];
          expect(chains.toSet().length, players);
        }
      }
    });
  });

  group('startGame', () {
    test('usa só os online, na ordem de entrada, e limpa entradas antigas', () {
      final room = Room(
        code: 'ABCDE',
        players: [
          _player('c', 3),
          _player('a', 1),
          _player('x', 2, online: false),
          _player('b', 2),
        ],
        entries: {
          0: {0: _entry(EntryType.text, 'a', 'velho')},
        },
      );
      final started = startGame(room, 5000);
      expect(started.status, RoomStatus.playing);
      expect(started.order, ['a', 'b', 'c']);
      expect(started.round, 0);
      expect(started.totalRounds, 3);
      expect(started.roundEndsAt, 5000 + writeDurationMs);
      expect(started.entries, isEmpty);
      expect(started.albumChain, 0);
      expect(started.players.length, 4);
    });

    test('limita a 8 jogadores', () {
      final room = Room(
        code: 'ABCDE',
        players: [for (var i = 0; i < 9; i++) _player('p$i', i)],
      );
      final started = startGame(room, 0);
      expect(started.order.length, 8);
      expect(started.order.contains('p8'), isFalse);
      expect(started.totalRounds, 8);
    });

    test('com menos de 2 online deixa a sala igual', () {
      final room = Room(
        code: 'ABCDE',
        players: [_player('a', 1), _player('b', 2, online: false)],
      );
      expect(identical(startGame(room, 0), room), isTrue);
    });
  });

  group('advance', () {
    test('devolve null se a rodada esperada mudou', () {
      final room = _playing(round: 1);
      expect(advance(room, expectedRound: 0, now: 999999), isNull);
    });

    test('devolve null se não está em andamento', () {
      final room = Room(code: 'ABCDE', order: const ['a', 'b']);
      expect(advance(room, expectedRound: 0, now: 999999), isNull);
    });

    test('devolve null se falta entrega antes da tolerância', () {
      final room = _playing(
        entries: {
          0: {0: _entry(EntryType.text, 'a', 'x')},
        },
      );
      expect(advance(room, expectedRound: 0, now: 61000), isNull);
      expect(advance(room, expectedRound: 0, now: 61000 + graceMs - 1), isNull);
    });

    test('avança quando todos entregaram, mesmo antes do fim do tempo', () {
      final room = _playing(
        entries: {
          0: {0: _entry(EntryType.text, 'a', 'x')},
          1: {0: _entry(EntryType.text, 'b', 'y')},
        },
      );
      final next = advance(room, expectedRound: 0, now: 20000)!;
      expect(next.status, RoomStatus.playing);
      expect(next.round, 1);
      expect(next.roundEndsAt, 20000 + drawDurationMs);
      expect(next.entries[0]![0]!.content, 'x');
      expect(next.entries[1]![0]!.content, 'y');
    });

    test('após a tolerância preenche o que falta em nome do dono', () {
      final room = _playing(
        entries: {
          0: {0: _entry(EntryType.text, 'a', 'x')},
        },
      );
      final next = advance(room, expectedRound: 0, now: 61000 + graceMs)!;
      expect(next.round, 1);
      final filled = next.entries[1]![0]!;
      expect(filled.authorId, 'b');
      expect(filled.type, EntryType.text);
      expect(filled.content, emptyText);
      expect(next.entries[0]![0]!.content, 'x');
    });

    test('desenho ausente vira lista vazia', () {
      final room = _playing(
        round: 1,
        roundEndsAt: 100000,
        entries: {
          0: {0: _entry(EntryType.text, 'a', 'x')},
          1: {0: _entry(EntryType.text, 'b', 'y')},
        },
      );
      final next = advance(room, expectedRound: 1, now: 100000 + graceMs)!;
      expect(next.round, 2);
      expect(next.roundEndsAt, 100000 + graceMs + writeDurationMs);
      final first = next.entries[1]![1]!;
      final second = next.entries[0]![1]!;
      expect(first.type, EntryType.drawing);
      expect(first.content, emptyDrawing);
      expect(first.authorId, 'a');
      expect(second.authorId, 'b');
      expect(second.content, emptyDrawing);
    });

    test('a última rodada leva ao álbum com albumChain 0', () {
      final room = _playing(
        round: 2,
        entries: {
          0: {2: _entry(EntryType.text, 'a', 'x')},
          1: {2: _entry(EntryType.text, 'b', 'y')},
        },
      );
      final next = advance(room, expectedRound: 2, now: 1000)!;
      expect(next.status, RoomStatus.album);
      expect(next.albumChain, 0);
    });
  });

  group('álbum', () {
    final album = Room(
      code: 'ABCDE',
      status: RoomStatus.album,
      players: [_player('a', 1), _player('b', 2)],
      order: const ['a', 'b'],
      round: 2,
      totalRounds: 3,
      entries: {
        0: {0: _entry(EntryType.text, 'a', 'x')},
      },
    );

    test('nextAlbumChain avança uma sequência por vez', () {
      final next = nextAlbumChain(album, expectedChain: 0)!;
      expect(next.albumChain, 1);
      expect(nextAlbumChain(next, expectedChain: 0), isNull);
      expect(nextAlbumChain(next, expectedChain: 1), isNull);
    });

    test('backToLobby mantém jogadores e apaga a partida', () {
      final lobby = backToLobby(album)!;
      expect(lobby.status, RoomStatus.lobby);
      expect(lobby.players.map((p) => p.id), ['a', 'b']);
      expect(lobby.entries, isEmpty);
      expect(lobby.order, isEmpty);
      expect(lobby.round, 0);
      expect(backToLobby(lobby), isNull);
    });
  });
}
