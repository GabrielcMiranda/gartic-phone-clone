import 'package:casseb_phone/features/lobby/lobby_screen.dart';
import 'package:casseb_phone/models/room.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Room _room(List<(String, bool)> players) => Room(
  code: 'ABCDE',
  players: [
    for (final (i, (id, online)) in players.indexed)
      Player(id: id, name: 'Nome $id', joinedAt: i, online: online),
  ],
);

void main() {
  late int starts;
  late int leaves;

  setUp(() {
    starts = 0;
    leaves = 0;
  });

  Future<void> pumpLobby(WidgetTester tester, Room room, String uid) =>
      tester.pumpWidget(
        MaterialApp(
          home: LobbyScreen(
            room: room,
            uid: uid,
            onStart: () => starts++,
            onLeave: () => leaves++,
          ),
        ),
      );

  FilledButton startButton(WidgetTester tester) => tester.widget<FilledButton>(
    find.ancestor(
      of: find.text('Começar'),
      matching: find.byType(FilledButton),
    ),
  );

  testWidgets('mostra código, jogadores e anfitrião', (tester) async {
    await pumpLobby(tester, _room([('a', true), ('b', true)]), 'b');

    expect(find.text('ABCDE'), findsOneWidget);
    expect(find.text('Nome a'), findsOneWidget);
    expect(find.text('Nome b'), findsOneWidget);
    expect(
      find.descendant(
        of: find.widgetWithText(ListTile, 'Nome a'),
        matching: find.text('Anfitrião'),
      ),
      findsOneWidget,
    );
    expect(find.text('Anfitrião'), findsOneWidget);
  });

  testWidgets('só o anfitrião vê Começar', (tester) async {
    await pumpLobby(tester, _room([('a', true), ('b', true)]), 'b');
    expect(find.text('Começar'), findsNothing);

    await pumpLobby(tester, _room([('a', true), ('b', true)]), 'a');
    expect(find.text('Começar'), findsOneWidget);
  });

  testWidgets('anfitrião offline passa o papel ao seguinte', (tester) async {
    await pumpLobby(
      tester,
      _room([('a', false), ('b', true), ('c', true)]),
      'b',
    );
    expect(find.text('Começar'), findsOneWidget);
  });

  testWidgets('Começar só fica ativo com 2 ou mais online', (tester) async {
    await pumpLobby(tester, _room([('a', true), ('b', false)]), 'a');
    expect(startButton(tester).onPressed, isNull);

    await pumpLobby(tester, _room([('a', true), ('b', true)]), 'a');
    expect(startButton(tester).onPressed, isNotNull);
    await tester.tap(find.text('Começar'));
    expect(starts, 1);
  });

  testWidgets('Sair chama onLeave', (tester) async {
    await pumpLobby(tester, _room([('a', true)]), 'a');
    await tester.tap(find.text('Sair'));
    expect(leaves, 1);
  });
}
