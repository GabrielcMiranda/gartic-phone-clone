import 'package:casseb_phone/app.dart';
import 'package:casseb_phone/data/game_repository.dart';
import 'package:casseb_phone/data/presence.dart';
import 'package:casseb_phone/data/room_repository.dart';
import 'package:casseb_phone/features/game/game_screen.dart';
import 'package:casseb_phone/game/game_controller.dart';
import 'package:casseb_phone/models/room.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes/fake_crash_reporter.dart';
import '../fakes/fake_room_backend.dart';
import '../fakes/fake_session.dart';

void main() {
  late FakeRoomBackend backend;
  late RoomRepository rooms;
  late GameRepository games;
  late FakeCrashReporter reporter;

  setUp(() {
    backend = FakeRoomBackend()..now = 1000;
    rooms = RoomRepository(backend);
    games = GameRepository(backend);
    reporter = FakeCrashReporter();
  });

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> pumpApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      CassebPhoneApp(
        reporter: reporter,
        session: FakeSession(),
        rooms: rooms,
        presence: Presence(backend),
        games: games,
        serverNow: backend.serverNow,
      ),
    );
  }

  String roomCode() => ((backend.root['rooms']! as Map).keys.single) as String;

  Future<Room> readRoom() async =>
      Room.fromMap(roomCode(), (await backend.get(roomCode()))!);

  Future<void> otherSubmits(String content) async {
    await games.submit(room: await readRoom(), uid: 'other', content: content);
  }

  testWidgets(
    'partida inteira de 2 jogadores, do lobby ao álbum e jogar de novo',
    (tester) async {
      await pumpApp(tester);

      await tester.enterText(find.byKey(const Key('name')), 'Ana');
      await tester.pump();
      await tester.tap(find.text('Criar sala'));
      await settle(tester);
      expect(find.text('Sala de espera'), findsOneWidget);

      backend.now = 2000;
      await rooms.joinRoom(code: roomCode(), uid: 'other', name: 'Beto');
      await settle(tester);
      expect(find.text('Beto'), findsOneWidget);

      await tester.tap(find.text('Começar'));
      await settle(tester);
      expect(find.text('Rodada 1 de 3'), findsOneWidget);
      expect(find.text('Escreva uma frase'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'um gato');
      await tester.tap(find.text('Pronto'));
      await settle(tester);
      expect(find.text('Aguardando os outros jogadores'), findsOneWidget);
      expect(find.textContaining('Faltam 1'), findsOneWidget);

      await otherSubmits('uma casa');
      await settle(tester);
      expect(find.text('Rodada 2 de 3'), findsOneWidget);
      expect(find.text('uma casa'), findsOneWidget);

      await tester.tap(find.text('Pronto'));
      await settle(tester);
      expect(find.text('Aguardando os outros jogadores'), findsOneWidget);

      await otherSubmits('[]');
      await settle(tester);
      expect(find.text('Rodada 3 de 3'), findsOneWidget);
      expect(find.text('O que é isto?'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'um jarro');
      await tester.tap(find.text('Pronto'));
      await settle(tester);
      await otherSubmits('um prato');
      await settle(tester);

      expect(find.text('Álbum 1 de 2'), findsOneWidget);
      expect(find.text('um gato'), findsOneWidget);
      expect(find.text('Fim de jogo!'), findsNothing);

      await tester.tap(find.text('Próxima'));
      await settle(tester);
      expect(find.text('Álbum 2 de 2'), findsOneWidget);
      expect(find.text('Fim de jogo!'), findsOneWidget);
      expect(find.text('uma casa'), findsOneWidget);

      await tester.tap(find.text('Jogar de novo'));
      await settle(tester);
      expect(find.text('Sala de espera'), findsOneWidget);
      expect(find.text('Começar'), findsOneWidget);
      final room = await readRoom();
      expect(room.status, RoomStatus.lobby);
      expect(room.entries, isEmpty);
      expect(room.players.length, 2);
      expect(reporter.keys['roomStatus'], 'lobby');
    },
  );

  testWidgets(
    'quem está na sala mas fora de order vê Aguarde a próxima partida',
    (tester) async {
      final room = Room(
        code: 'ABCDE',
        status: RoomStatus.playing,
        players: const [
          Player(id: 'a', name: 'Ana', joinedAt: 1, online: true),
          Player(id: 'b', name: 'Beto', joinedAt: 2, online: true),
          Player(id: 'c', name: 'Cris', joinedAt: 3, online: true),
        ],
        order: const ['a', 'b'],
        totalRounds: 3,
        roundEndsAt: 61000,
      );
      final controller = GameController(
        games: games,
        reporter: reporter,
        uid: 'c',
        serverNow: backend.serverNow,
      );
      await tester.pumpWidget(
        MaterialApp(
          home: GameScreen(room: room, controller: controller),
        ),
      );
      expect(find.text('Aguarde a próxima partida'), findsOneWidget);
      expect(find.text('Pronto'), findsNothing);
    },
  );
}
