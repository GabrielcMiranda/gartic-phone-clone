import 'package:casseb_phone/features/drawing/drawing_canvas.dart';
import 'package:casseb_phone/features/drawing/stroke.dart';
import 'package:casseb_phone/features/game/draw_screen.dart';
import 'package:casseb_phone/features/game/write_screen.dart';
import 'package:casseb_phone/models/room.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  testWidgets('sem anterior pede uma frase', (tester) async {
    await tester.pumpWidget(
      _wrap(WriteScreen(onChanged: (_) {}, onSubmit: (_) {})),
    );
    expect(find.text('Escreva uma frase'), findsOneWidget);
  });

  testWidgets('com desenho anterior mostra o desenho e pergunta', (
    tester,
  ) async {
    final drawing = Entry(
      type: EntryType.drawing,
      authorId: 'a',
      content: encodeStrokes([
        Stroke(color: 0xFF000000, width: 6, points: [10, 10, 200, 200]),
      ]),
    );
    await tester.pumpWidget(
      _wrap(
        WriteScreen(previous: drawing, onChanged: (_) {}, onSubmit: (_) {}),
      ),
    );
    expect(find.byType(DrawingView), findsOneWidget);
    expect(find.text('O que é isto?'), findsOneWidget);
  });

  testWidgets('texto vazio ou só espaços não envia', (tester) async {
    final sent = <String>[];
    await tester.pumpWidget(
      _wrap(WriteScreen(onChanged: (_) {}, onSubmit: sent.add)),
    );
    await tester.tap(find.text('Pronto'));
    await tester.pump();
    await tester.enterText(find.byType(TextField), '   ');
    await tester.tap(find.text('Pronto'));
    await tester.pump();
    expect(sent, isEmpty);
  });

  testWidgets('mais de 80 caracteres não entra e rascunho é informado', (
    tester,
  ) async {
    final drafts = <String>[];
    await tester.pumpWidget(
      _wrap(WriteScreen(onChanged: drafts.add, onSubmit: (_) {})),
    );
    await tester.enterText(find.byType(TextField), 'a' * 100);
    await tester.pump();
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text.length,
      80,
    );
    expect(drafts.last.length, 80);
  });

  testWidgets('envia o texto aparado uma única vez', (tester) async {
    final sent = <String>[];
    await tester.pumpWidget(
      _wrap(WriteScreen(onChanged: (_) {}, onSubmit: sent.add)),
    );
    await tester.enterText(find.byType(TextField), '  um gato  ');
    await tester.tap(find.text('Pronto'));
    await tester.pump();
    await tester.tap(find.text('Pronto'));
    await tester.pump();
    expect(sent, ['um gato']);
  });

  testWidgets('desenho mostra frase, cores, espessuras e controles', (
    tester,
  ) async {
    final sent = <String>[];
    await tester.pumpWidget(
      _wrap(
        DrawScreen(
          previous: const Entry(
            type: EntryType.text,
            authorId: 'a',
            content: 'um gato voador',
          ),
          onChanged: (_) {},
          onSubmit: sent.add,
        ),
      ),
    );
    expect(find.text('um gato voador'), findsOneWidget);
    expect(
      find.byWidgetPredicate((w) => w.key.toString().contains('color-')),
      findsNWidgets(8),
    );
    expect(
      find.byWidgetPredicate((w) => w.key.toString().contains('width-')),
      findsNWidgets(3),
    );
    expect(find.byTooltip('Desfazer'), findsOneWidget);
    expect(find.byTooltip('Limpar'), findsOneWidget);
    await tester.tap(find.text('Pronto'));
    await tester.pump();
    await tester.tap(find.text('Pronto'));
    await tester.pump();
    expect(sent.length, 1);
  });

  testWidgets('desenhar informa o rascunho', (tester) async {
    final drafts = <String>[];
    await tester.pumpWidget(
      _wrap(
        DrawScreen(
          previous: const Entry(
            type: EntryType.text,
            authorId: 'a',
            content: 'x',
          ),
          onChanged: drafts.add,
          onSubmit: (_) {},
        ),
      ),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(DrawingCanvas)),
    );
    await gesture.moveBy(const Offset(40, 40));
    await gesture.moveBy(const Offset(40, 0));
    await gesture.up();
    await tester.pump();
    expect(drafts, isNotEmpty);
    expect(decodeStrokes(drafts.last), isNotEmpty);
  });
}
