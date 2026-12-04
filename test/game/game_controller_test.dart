import 'package:casseb_phone/data/game_repository.dart';
import 'package:casseb_phone/game/game_controller.dart';
import 'package:casseb_phone/game/game_rules.dart';
import 'package:casseb_phone/models/room.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes/fake_crash_reporter.dart';
import '../fakes/fake_room_backend.dart';

class _RecordingGames extends GameRepository {
  _RecordingGames(super.backend, this.events);

  final List<String> events;
  final List<int> advances = [];
  Object? submitError;

  @override
  Future<void> submit({
    required Room room,
    required String uid,
    required String content,
  }) async {
    if (submitError case final Object error) throw error;
    events.add('submit:$content');
    return super.submit(room: room, uid: uid, content: content);
  }

  @override
  Future<void> tryAdvance(Room room) {
    events.add('advance:${room.round}');
    advances.add(room.round);
    return super.tryAdvance(room);
  }
}

Entry _entry(EntryType type, String author, String content) =>
    Entry(type: type, authorId: author, content: content);

Room _room({
  int round = 0,
  int roundEndsAt = 61000,
  RoomStatus status = RoomStatus.playing,
  List<String> order = const ['a', 'b'],
  Map<int, Map<int, Entry>> entries = const {},
}) => Room(
  code: 'ABCDE',
  status: status,
  players: const [
    Player(id: 'a', name: 'Ana', joinedAt: 1, online: true),
    Player(id: 'b', name: 'Beto', joinedAt: 2, online: true),
  ],
  order: order,
  round: round,
  totalRounds: 3,
  roundEndsAt: roundEndsAt,
  entries: entries,
);

void main() {
  late FakeRoomBackend backend;
  late FakeCrashReporter reporter;
  late List<String> events;
  late _RecordingGames games;
  late List<Duration> delays;
  late int deviceClock;
  late GameController controller;

  GameController build({String uid = 'a'}) => GameController(
    games: games,
    reporter: reporter,
    uid: uid,
    serverNow: backend.serverNow,
    clock: () => deviceClock,
    delay: (d) async {
      events.add('delay:${d.inMilliseconds}');
      delays.add(d);
    },
  );

  void seed(Room room) => backend.write('rooms/ABCDE', room.toMap());

  setUp(() {
    backend = FakeRoomBackend()..now = 50000;
    reporter = FakeCrashReporter();
    events = [];
    delays = [];
    games = _RecordingGames(backend, events);
    deviceClock = 50000 + 10 * 60 * 1000;
    controller = build();
  });

  group('relógio', () {
    test(
      'com o celular 10 minutos adiantado, now() segue o servidor',
      () async {
        await controller.init();
        expect(controller.now(), 50000);
        deviceClock += 2500;
        expect(controller.now(), 52500);
      },
    );

    test('falha ao medir o servidor não derruba e registra erro', () async {
      controller = GameController(
        games: games,
        reporter: reporter,
        uid: 'a',
        serverNow: () async => throw StateError('sem rede'),
        clock: () => deviceClock,
      );
      await controller.init();
      expect(controller.now(), deviceClock);
      expect(reporter.errors.length, 1);
      expect(reporter.errors.single.fatal, isFalse);
    });
  });

  group('fim do tempo', () {
    test('envia o rascunho e, 5 s depois, chama tryAdvance', () async {
      final room = _room();
      seed(room);
      controller.onRoom(room);
      controller.setDraft('meu rascunho');
      await controller.onTimeUp();
      expect(events.take(3).toList(), [
        'submit:meu rascunho',
        'delay:5000',
        'advance:0',
      ]);
      expect(delays.first, const Duration(seconds: 5));
      final stored = Room.fromMap('ABCDE', (await backend.get('ABCDE'))!);
      expect(stored.entries[0]![0]!.content, 'meu rascunho');
    });

    test('sem rascunho envia o texto vazio padrão', () async {
      final room = _room();
      seed(room);
      controller.onRoom(room);
      await controller.onTimeUp();
      expect(events.first, 'submit:$emptyText');
    });

    test('sem rascunho na rodada de desenho envia lista vazia', () async {
      final room = _room(
        round: 1,
        entries: {
          1: {0: _entry(EntryType.text, 'b', 'um gato')},
        },
      );
      seed(room);
      controller.onRoom(room);
      await controller.onTimeUp();
      expect(events.first, 'submit:$emptyDrawing');
    });

    test('não reenvia quem já entregou', () async {
      final room = _room(
        entries: {
          0: {0: _entry(EntryType.text, 'a', 'x')},
        },
      );
      seed(room);
      controller.onRoom(room);
      await controller.onTimeUp();
      expect(events.where((e) => e.startsWith('submit')), isEmpty);
      expect(events.contains('advance:0'), isTrue);
    });

    test('quem está fora de order não envia nem avança', () async {
      final room = _room(order: const ['b']);
      seed(room);
      controller = build(uid: 'a');
      controller.onRoom(room);
      await controller.onTimeUp();
      expect(events, isEmpty);
    });

    test('para de tentar quando a rodada muda durante as tentativas', () async {
      final room = _room();
      seed(room);
      var delayCalls = 0;
      controller = GameController(
        games: games,
        reporter: reporter,
        uid: 'a',
        serverNow: backend.serverNow,
        clock: () => deviceClock,
        delay: (d) async {
          delayCalls++;
          if (delayCalls == 2) {
            controller.onRoom(_room(round: 1, roundEndsAt: 150000));
          }
        },
      );
      controller.onRoom(room);
      await controller.onTimeUp();
      expect(games.advances, [0]);
    });
  });

  group('avanço', () {
    final all = {
      0: {0: _entry(EntryType.text, 'a', 'x')},
      1: {0: _entry(EntryType.text, 'b', 'y')},
    };

    test('todos entregaram: chama tryAdvance uma vez por rodada', () async {
      final room = _room(entries: all);
      seed(room);
      controller.onRoom(room);
      controller.onRoom(room);
      controller.onRoom(_room(entries: all));
      expect(games.advances, [0]);

      final round1 = _room(round: 1, roundEndsAt: 150000, entries: all);
      controller.onRoom(round1);
      expect(games.advances, [0]);

      final delivered1 = _room(
        round: 1,
        roundEndsAt: 150000,
        entries: {
          ...all,
          1: {...all[1]!, 1: _entry(EntryType.drawing, 'a', '[]')},
          0: {...all[0]!, 1: _entry(EntryType.drawing, 'b', '[]')},
        },
      );
      controller.onRoom(delivered1);
      controller.onRoom(delivered1);
      expect(games.advances, [0, 1]);
    });

    test('falta entrega: não chama tryAdvance', () {
      controller.onRoom(
        _room(
          entries: {
            0: {0: _entry(EntryType.text, 'a', 'x')},
          },
        ),
      );
      expect(games.advances, isEmpty);
    });

    test(
      'falha no tryAdvance registra erro e permite nova tentativa',
      () async {
        final room = _room(entries: all);
        backend = FakeRoomBackend();
        final failing = _FailingAdvance(backend, events);
        controller = GameController(
          games: failing,
          reporter: reporter,
          uid: 'a',
          serverNow: backend.serverNow,
          clock: () => deviceClock,
        );
        controller.onRoom(room);
        await Future<void>.delayed(Duration.zero);
        expect(reporter.errors.length, 1);
        expect(reporter.errors.single.fatal, isFalse);
        controller.onRoom(room);
        expect(failing.attempts, 2);
      },
    );
  });

  group('envio e estado', () {
    test('rodada nova limpa rascunho e submitted', () async {
      final room = _room();
      seed(room);
      controller.onRoom(room);
      controller.setDraft('antigo');
      await controller.submit('antigo');
      expect(controller.submitted, isTrue);

      controller.onRoom(_room(round: 1, roundEndsAt: 150000));
      expect(controller.submitted, isFalse);
      await controller.onTimeUp();
      expect(events.contains('submit:antigo'), isTrue);
      expect(events.where((e) => e == 'submit:antigo').length, 1);
      expect(events.contains('submit:$emptyDrawing'), isTrue);
    });

    test(
      'falha ao enviar registra erro não fatal e permite tentar de novo',
      () async {
        final room = _room();
        seed(room);
        controller.onRoom(room);
        games.submitError = StateError('sem rede');
        await controller.submit('oi');
        expect(controller.submitted, isFalse);
        expect(controller.sendFailures, 1);
        expect(reporter.errors.length, 1);
        expect(reporter.errors.single.fatal, isFalse);

        games.submitError = null;
        await controller.submit('oi');
        expect(controller.submitted, isTrue);
      },
    );

    test('envio duplo simultâneo grava uma vez só', () async {
      final room = _room();
      seed(room);
      controller.onRoom(room);
      await Future.wait([controller.submit('a1'), controller.submit('a2')]);
      expect(events.where((e) => e.startsWith('submit')).length, 1);
    });

    test('reabrir o app no meio da rodada com entrega feita dá submitted', () {
      final room = _room(
        entries: {
          0: {0: _entry(EntryType.text, 'a', 'x')},
        },
      );
      controller.onRoom(room);
      expect(controller.submitted, isTrue);
    });

    test('previous devolve a entrada anterior da sequência recebida', () {
      final room = _room(
        round: 1,
        entries: {
          1: {0: _entry(EntryType.text, 'b', 'um gato')},
          0: {0: _entry(EntryType.text, 'a', 'uma casa')},
        },
      );
      controller.onRoom(room);
      expect(controller.previous?.content, 'um gato');
      controller = build(uid: 'b');
      controller.onRoom(room);
      expect(controller.previous?.content, 'uma casa');
    });

    test('previous é nulo na primeira rodada', () {
      controller.onRoom(_room());
      expect(controller.previous, isNull);
    });

    test('registra roomStatus e round no Crashlytics', () async {
      controller.onRoom(_room());
      await Future<void>.delayed(Duration.zero);
      expect(reporter.keys['roomStatus'], 'playing');
      expect(reporter.keys['round'], 0);
      controller.onRoom(_room(status: RoomStatus.album, round: 2));
      await Future<void>.delayed(Duration.zero);
      expect(reporter.keys['roomStatus'], 'album');
      expect(reporter.keys['round'], 2);
      expect(reporter.keys.keys.toSet(), {'roomStatus', 'round'});
    });
  });
}

class _FailingAdvance extends GameRepository {
  _FailingAdvance(super.backend, this.events);

  final List<String> events;
  int attempts = 0;

  @override
  Future<void> tryAdvance(Room room) async {
    attempts++;
    throw StateError('falhou');
  }
}
