import 'package:casseb_phone/data/presence.dart';
import 'package:casseb_phone/data/room_repository.dart';
import 'package:casseb_phone/features/lobby/lobby_screen.dart';
import 'package:casseb_phone/features/room/room_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes/fake_room_backend.dart';

void main() {
  late FakeRoomBackend backend;
  late int exits;

  setUp(() {
    backend = FakeRoomBackend();
    exits = 0;
  });

  void seed(String status) => backend.write('rooms/ABCDE', {
    'status': status,
    'players': {
      'me': {'name': 'Eu', 'joinedAt': 1, 'online': true},
      'other': {'name': 'Outro', 'joinedAt': 2, 'online': true},
    },
  });

  Future<void> pumpRoom(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: RoomScreen(
          code: 'ABCDE',
          uid: 'me',
          rooms: RoomRepository(backend),
          presence: Presence(backend),
          playingBuilder: (room) => const Text('tela de jogo'),
          albumBuilder: (room) => const Text('tela do álbum'),
          onStart: (room) {},
          onExit: () => exits++,
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('lobby mostra a sala de espera', (tester) async {
    seed('lobby');
    await pumpRoom(tester);
    expect(find.byType(LobbyScreen), findsOneWidget);
  });

  testWidgets('playing usa playingBuilder', (tester) async {
    seed('playing');
    await pumpRoom(tester);
    expect(find.text('tela de jogo'), findsOneWidget);
  });

  testWidgets('album usa albumBuilder', (tester) async {
    seed('album');
    await pumpRoom(tester);
    expect(find.text('tela do álbum'), findsOneWidget);
  });

  testWidgets('troca de tela quando o status muda', (tester) async {
    seed('lobby');
    await pumpRoom(tester);
    backend.write('rooms/ABCDE/status', 'playing');
    await tester.pump();
    expect(find.text('tela de jogo'), findsOneWidget);
  });

  testWidgets('sala null mostra encerrada e volta ao início', (tester) async {
    await pumpRoom(tester);
    expect(find.text('Esta sala foi encerrada'), findsOneWidget);
    await tester.tap(find.text('Voltar ao início'));
    expect(exits, 1);
  });

  testWidgets('marca o jogador online ao conectar', (tester) async {
    seed('lobby');
    backend.write('rooms/ABCDE/players/me/online', false);
    await pumpRoom(tester);
    backend.setConnected(true);
    await tester.pump();
    expect(backend.read('rooms/ABCDE/players/me/online'), isTrue);
  });

  testWidgets('voltar do Android pede confirmação antes de sair', (
    tester,
  ) async {
    seed('lobby');
    await pumpRoom(tester);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Sair da sala?'), findsOneWidget);

    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(exits, 0);
    expect(find.byType(LobbyScreen), findsOneWidget);
    expect(backend.read('rooms/ABCDE/players/me'), isNotNull);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Sair'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(exits, 1);
    expect(backend.read('rooms/ABCDE/players/me'), isNull);
    expect(backend.pendingOnDisconnect, isEmpty);
  });

  testWidgets('Sair do lobby também pede confirmação', (tester) async {
    seed('lobby');
    await pumpRoom(tester);
    await tester.tap(find.text('Sair'));
    await tester.pumpAndSettle();
    expect(find.text('Sair da sala?'), findsOneWidget);
  });
}
