import 'package:casseb_phone/core/theme.dart';
import 'package:casseb_phone/data/game_repository.dart';
import 'package:casseb_phone/data/room_repository.dart';
import 'package:casseb_phone/features/album/album_screen.dart';
import 'package:casseb_phone/features/game/game_screen.dart';
import 'package:casseb_phone/features/home/home_screen.dart';
import 'package:casseb_phone/features/lobby/lobby_screen.dart';
import 'package:casseb_phone/game/game_controller.dart';
import 'package:casseb_phone/models/room.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes/fake_crash_reporter.dart';
import '../fakes/fake_room_backend.dart';
import '../fakes/fake_session.dart';

const _drawing = '[{"c":4278190080,"w":6,"p":[10,10,300,300,500,100]}]';

Room _room({
  RoomStatus status = RoomStatus.lobby,
  int round = 0,
  int albumChain = 0,
  Map<int, Map<int, Entry>> entries = const {},
}) => Room(
  code: 'ABCDE',
  status: status,
  players: [
    for (var i = 0; i < 8; i++)
      Player(
        id: 'p$i',
        name: i == 1 ? 'Nome bem comprido' : 'Jogador $i',
        joinedAt: i,
        online: i != 3,
      ),
  ],
  order: const ['p0', 'p1'],
  round: round,
  totalRounds: 3,
  roundEndsAt: 61000,
  albumChain: albumChain,
  entries: entries,
);

void main() {
  late FakeRoomBackend backend;

  setUp(() => backend = FakeRoomBackend());

  Future<void> pumpScreen(
    WidgetTester tester,
    Widget screen, {
    required double keyboard,
  }) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(viewInsets: EdgeInsets.only(bottom: keyboard)),
          child: child!,
        ),
        home: screen,
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
  }

  GameController controllerFor(String uid) => GameController(
    games: GameRepository(backend),
    reporter: FakeCrashReporter(),
    uid: uid,
    serverNow: backend.serverNow,
    clock: () => 1000,
  );

  final screens = <String, Widget Function()>{
    'início': () => HomeScreen(
      session: FakeSession(),
      rooms: RoomRepository(backend),
      reporter: FakeCrashReporter(),
      onEntered: (_, _) {},
    ),
    'lobby': () =>
        LobbyScreen(room: _room(), uid: 'p0', onStart: () {}, onLeave: () {}),
    'escrita': () => GameScreen(
      room: _room(status: RoomStatus.playing),
      controller: controllerFor('p0'),
    ),
    'escrita com desenho recebido': () => GameScreen(
      room: _room(
        status: RoomStatus.playing,
        round: 2,
        entries: {
          0: {
            1: const Entry(
              type: EntryType.drawing,
              authorId: 'p1',
              content: _drawing,
            ),
          },
        },
      ),
      controller: controllerFor('p0'),
    ),
    'desenho': () => GameScreen(
      room: _room(
        status: RoomStatus.playing,
        round: 1,
        entries: {
          1: {
            0: const Entry(
              type: EntryType.text,
              authorId: 'p1',
              content: 'Um gato tocando violão debaixo da chuva forte',
            ),
          },
        },
      ),
      controller: controllerFor('p0'),
    ),
    'espera': () => GameScreen(
      room: _room(
        status: RoomStatus.playing,
        entries: {
          0: {
            0: const Entry(type: EntryType.text, authorId: 'p0', content: 'oi'),
          },
        },
      ),
      controller: controllerFor('p0'),
    ),
    'álbum': () => AlbumScreen(
      room: _room(
        status: RoomStatus.album,
        entries: {
          0: {
            0: const Entry(
              type: EntryType.text,
              authorId: 'p0',
              content: 'Um gato tocando violão debaixo da chuva forte',
            ),
            1: const Entry(
              type: EntryType.drawing,
              authorId: 'p1',
              content: _drawing,
            ),
            2: const Entry(
              type: EntryType.text,
              authorId: 'p5',
              content: 'Uma cobra',
            ),
          },
        },
      ),
      uid: 'p0',
      onNext: () {},
      onPlayAgain: () {},
      onLeave: () {},
    ),
  };

  for (final keyboard in [0.0, 300.0]) {
    for (final entry in screens.entries) {
      testWidgets(
        '${entry.key} em 360x640 ${keyboard > 0 ? 'com' : 'sem'} teclado aberto',
        (tester) async {
          await pumpScreen(tester, entry.value(), keyboard: keyboard);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}
