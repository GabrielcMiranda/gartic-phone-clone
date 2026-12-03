import 'package:casseb_phone/features/game/round_timer.dart';
import 'package:casseb_phone/features/game/waiting_screen.dart';
import 'package:casseb_phone/models/room.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget host(Widget child) => MaterialApp(home: Scaffold(body: child));

  testWidgets('mostra segundos restantes e nunca negativos', (tester) async {
    var now = 1000;
    await tester.pumpWidget(
      host(RoundTimer(endsAt: 4000, now: () => now, onExpired: () {})),
    );
    expect(find.text('3'), findsOneWidget);
    now = 3000;
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('1'), findsOneWidget);
    now = 9000;
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('0'), findsOneWidget);
    expect(find.textContaining('-'), findsNothing);
  });

  testWidgets('onExpired roda uma vez por endsAt e reinicia se mudar', (
    tester,
  ) async {
    var now = 0;
    var expired = 0;
    Widget build(int endsAt) => host(
      RoundTimer(endsAt: endsAt, now: () => now, onExpired: () => expired++),
    );
    await tester.pumpWidget(build(2000));
    await tester.pump(const Duration(seconds: 1));
    expect(expired, 0);
    now = 2500;
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(expired, 1);
    await tester.pumpWidget(build(5000));
    await tester.pump(const Duration(seconds: 1));
    expect(expired, 1);
    now = 6000;
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(expired, 2);
  });

  testWidgets('espera mostra entregues, faltantes e offline', (tester) async {
    final room = Room(
      code: 'ABCDE',
      status: RoomStatus.playing,
      players: const [
        Player(id: 'a', name: 'Ana', joinedAt: 1, online: true),
        Player(id: 'b', name: 'Beto', joinedAt: 2, online: true),
        Player(id: 'c', name: 'Cris', joinedAt: 3, online: false),
      ],
      order: const ['a', 'b', 'c'],
      round: 0,
      totalRounds: 3,
      entries: const {
        0: {0: Entry(type: EntryType.text, authorId: 'a', content: 'x')},
      },
    );
    await tester.pumpWidget(host(WaitingScreen(room: room)));
    expect(find.text('Ana'), findsOneWidget);
    expect(find.text('Beto'), findsOneWidget);
    expect(find.text('Cris'), findsOneWidget);
    expect(find.text('Entregou'), findsOneWidget);
    expect(find.text('Escrevendo...'), findsOneWidget);
    expect(find.text('Offline'), findsOneWidget);
    expect(find.textContaining('Faltam 2'), findsOneWidget);
  });
}
