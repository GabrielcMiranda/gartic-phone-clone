import 'package:casseb_phone/data/room_repository.dart';
import 'package:casseb_phone/features/home/home_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes/fake_crash_reporter.dart';
import '../fakes/fake_room_backend.dart';
import '../fakes/fake_session.dart';

void main() {
  late FakeRoomBackend backend;
  late FakeSession session;
  late FakeCrashReporter reporter;
  late List<(String, String)> entered;

  setUp(() {
    backend = FakeRoomBackend();
    session = FakeSession();
    reporter = FakeCrashReporter();
    entered = [];
  });

  Future<void> pumpHome(WidgetTester tester) => tester.pumpWidget(
    MaterialApp(
      home: HomeScreen(
        session: session,
        rooms: RoomRepository(backend),
        reporter: reporter,
        onEntered: (code, uid) => entered.add((code, uid)),
      ),
    ),
  );

  ButtonStyleButton button(WidgetTester tester, String label) =>
      tester.widget<ButtonStyleButton>(
        find.ancestor(
          of: find.text(label),
          matching: find.bySubtype<ButtonStyleButton>(),
        ),
      );

  Future<void> typeName(WidgetTester tester, String name) =>
      tester.enterText(find.byKey(const Key('name')), name);

  Future<void> typeCode(WidgetTester tester, String code) =>
      tester.enterText(find.byKey(const Key('code')), code);

  void seedRoom(String status, int players) {
    backend.write('rooms/ABCDE', {
      'status': status,
      'players': {
        for (var i = 0; i < players; i++)
          'u$i': {'name': 'P$i', 'joinedAt': i, 'online': true},
      },
    });
  }

  testWidgets('Como jogar abre as regras', (tester) async {
    await pumpHome(tester);
    await tester.tap(find.text('Como jogar'));
    await tester.pumpAndSettle();
    expect(find.textContaining('90 s para desenhar'), findsOneWidget);
  });

  testWidgets('sem nome, Criar sala e Entrar ficam desativados', (
    tester,
  ) async {
    await pumpHome(tester);
    await typeCode(tester, 'ABCDE');
    await typeName(tester, '   ');
    await tester.pump();

    expect(button(tester, 'Criar sala').onPressed, isNull);
    expect(button(tester, 'Entrar').onPressed, isNull);
  });

  testWidgets('com nome, criar chama onEntered', (tester) async {
    await pumpHome(tester);
    await typeName(tester, '  Ana ');
    await tester.pump();
    await tester.tap(find.text('Criar sala'));
    await tester.pumpAndSettle();

    expect(entered, hasLength(1));
    final (code, uid) = entered.single;
    expect(uid, 'me');
    expect(backend.read('rooms/$code/players/me/name'), 'Ana');
  });

  testWidgets('entrar com código válido chama onEntered', (tester) async {
    seedRoom('lobby', 1);
    await pumpHome(tester);
    await typeName(tester, 'Bia');
    await typeCode(tester, 'ab cde');
    await tester.pump();
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();

    expect(entered, [('ABCDE', 'me')]);
  });

  for (final (status, players, message) in [
    (null, 0, 'Sala não encontrada'),
    ('lobby', 8, 'Sala cheia'),
    ('playing', 2, 'A partida já começou'),
  ]) {
    testWidgets('mostra "$message"', (tester) async {
      if (status != null) seedRoom(status, players);
      await pumpHome(tester);
      await typeName(tester, 'Bia');
      await typeCode(tester, 'ABCDE');
      await tester.pump();
      await tester.tap(find.text('Entrar'));
      await tester.pumpAndSettle();

      expect(find.text(message), findsOneWidget);
      expect(entered, isEmpty);
    });
  }

  testWidgets('falha mostra erro de conexão e registra erro não fatal', (
    tester,
  ) async {
    session.error = Exception('offline');
    await pumpHome(tester);
    await typeName(tester, 'Ana');
    await tester.pump();
    await tester.tap(find.text('Criar sala'));
    await tester.pumpAndSettle();

    expect(find.text('Sem conexão. Tente de novo.'), findsOneWidget);
    expect(button(tester, 'Criar sala').onPressed, isNotNull);
    expect(reporter.errors.single.fatal, isFalse);
  });

  testWidgets('espera acima de 10 s mostra erro e libera os botões', (
    tester,
  ) async {
    session.hang = true;
    await pumpHome(tester);
    await typeName(tester, 'Ana');
    await tester.pump();
    await tester.tap(find.text('Criar sala'));
    await tester.pump();

    expect(button(tester, 'Criar sala').onPressed, isNull);
    await tester.pump(const Duration(seconds: 9));
    expect(find.text('Sem conexão. Tente de novo.'), findsNothing);

    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Sem conexão. Tente de novo.'), findsOneWidget);
    expect(button(tester, 'Criar sala').onPressed, isNotNull);
    expect(button(tester, 'Entrar').onPressed, isNull);
    expect(reporter.errors.single.fatal, isFalse);
  });
}
