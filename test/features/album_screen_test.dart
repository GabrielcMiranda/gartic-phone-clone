import 'package:casseb_phone/features/album/album_screen.dart';
import 'package:casseb_phone/features/drawing/drawing_canvas.dart';
import 'package:casseb_phone/models/room.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Room _room({int chain = 0, List<String> order = const ['a', 'b']}) => Room(
  code: 'ABCDE',
  status: RoomStatus.album,
  players: [
    const Player(id: 'a', name: 'Ana', joinedAt: 1, online: true),
    const Player(id: 'b', name: 'Beto', joinedAt: 2, online: true),
  ],
  order: order,
  totalRounds: 3,
  albumChain: chain,
  entries: {
    0: {
      0: const Entry(type: EntryType.text, authorId: 'a', content: 'um gato'),
      1: const Entry(
        type: EntryType.drawing,
        authorId: 'b',
        content: '[{"c":4278190080,"w":6,"p":[10,10,300,300]}]',
      ),
      2: const Entry(type: EntryType.text, authorId: 'x', content: 'um rato'),
    },
    1: {0: const Entry(type: EntryType.text, authorId: 'b', content: 'um cão')},
  },
);

void main() {
  int next = 0, again = 0, leave = 0;

  setUp(() {
    next = 0;
    again = 0;
    leave = 0;
  });

  Future<void> pump(WidgetTester tester, Room room, String uid) =>
      tester.pumpWidget(
        MaterialApp(
          home: AlbumScreen(
            room: room,
            uid: uid,
            onNext: () => next++,
            onPlayAgain: () => again++,
            onLeave: () => leave++,
          ),
        ),
      );

  testWidgets('mostra as entradas da sequência em ordem com autores', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pump(tester, _room(), 'a');
    expect(find.text('um gato'), findsOneWidget);
    expect(find.byType(DrawingView), findsOneWidget);
    expect(find.text('um rato'), findsOneWidget);
    expect(find.text('um cão'), findsNothing);
    expect(find.text('Ana'), findsOneWidget);
    expect(find.text('Beto'), findsOneWidget);
    expect(find.text('Jogador que saiu'), findsOneWidget);
    final gato = tester.getTopLeft(find.text('um gato')).dy;
    final rato = tester.getTopLeft(find.text('um rato')).dy;
    expect(gato < rato, isTrue);
  });

  testWidgets('anfitrião vê Próxima fora da última sequência', (tester) async {
    await pump(tester, _room(), 'a');
    expect(find.text('Próxima'), findsOneWidget);
    expect(find.text('Jogar de novo'), findsNothing);
    expect(find.text('Fim de jogo!'), findsNothing);
    await tester.tap(find.text('Próxima'));
    expect(next, 1);
  });

  testWidgets('não anfitrião não vê Próxima', (tester) async {
    await pump(tester, _room(), 'b');
    expect(find.text('Próxima'), findsNothing);
  });

  testWidgets('última sequência: fim de jogo e Jogar de novo só ao anfitrião', (
    tester,
  ) async {
    await pump(tester, _room(chain: 1), 'a');
    expect(find.text('Fim de jogo!'), findsOneWidget);
    expect(find.text('Jogar de novo'), findsOneWidget);
    expect(find.text('Próxima'), findsNothing);
    await tester.tap(find.text('Jogar de novo'));
    expect(again, 1);

    await pump(tester, _room(chain: 1), 'b');
    expect(find.text('Fim de jogo!'), findsOneWidget);
    expect(find.text('Jogar de novo'), findsNothing);
  });

  testWidgets('Sair chama onLeave', (tester) async {
    await pump(tester, _room(), 'b');
    await tester.tap(find.text('Sair'));
    expect(leave, 1);
  });
}
